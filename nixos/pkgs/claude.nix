# Claude Code extras shared by every host (framework, WSL)
{ config, pkgs, pkgs-unstable, inputs, ... }:

let
  # Built with unstable Go: go.mod requires Go >= 1.25.7
  claude-statusline = pkgs-unstable.callPackage ./claude-statusline.nix {
    src = inputs.claude-statusline;
  };

  # Where this repo is checked out on every host. settings.json is linked to the
  # live checkout (not the Nix store) because Claude Code writes back to it
  # (/config, /model, plugin toggles); those edits show up as git diffs here.
  repoDir = "${config.home.homeDirectory}/Development/nixos-config";

  # SessionStart hook for Rex (see below). writeShellApplication runs it with
  # `set -euo pipefail`, so a failing `rex` still shows as a hook error.
  rex-claude-session-start = pkgs.writeShellApplication {
    name = "rex-claude-session-start";
    text = builtins.readFile ../../home/config/claude/hooks/rex-session-start.sh;
  };

  # UserPromptSubmit hook for Rex (see below)
  rex-tab-label = pkgs.writeShellApplication {
    name = "rex-tab-label";
    runtimeInputs = [ pkgs.jq ];
    text = builtins.readFile ../../home/config/claude/hooks/rex-tab-label.sh;
  };
in
{
  home.packages = [
    claude-statusline
    rex-claude-session-start
    rex-tab-label
  ];

  home.file.".claude/settings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${repoDir}/home/config/claude/settings.json";

  # Rex (Superlogical's terminal multiplexer) skill for Claude Code.
  # WORKAROUND: normally `rex skill setup` installs this, but on WSL the CLI is
  # the Windows rex.exe, which writes to the Windows ~\.claude instead of this
  # one, and on Linux hosts Rex has no client yet. The file is a version-
  # independent stub (it runs `rex __internal skill` for the real guide), so a
  # read-only copy is fine. Drop this and run `rex skill setup` once Rex has a
  # Linux client.
  #
  # Its SessionStart hook in settings.json (JSON has no comments, so it is
  # documented here) runs rex-claude-session-start instead of the stock
  # `rex __internal session-start` that `rex skill setup` writes, so
  # `rex skill status` may report the hook as changed. The script:
  # - WORKAROUND: on hosts without Rex (framework) prints a
  #   {"systemMessage": …} warning, which Claude Code shows to the user
  #   (plain SessionStart stdout would only go into Claude's context), instead
  #   of erroring at every session start. Drop once every host has a Rex
  #   client.
  # - Keeps Rex's session naming off and tells Claude to name its own tab
  #   instead (`rex window rename`), since agents sharing a session would
  #   overwrite each other's session label. Rex has no option for this, so
  #   keep it after restoring the stock hook.
  #
  # Its UserPromptSubmit hook, also in settings.json, runs the stock
  # `rex __internal prompt-submit`, which tells Claude which Rex app (desktop
  # or iPhone) each prompt came from. Two changes from stock:
  # - WORKAROUND: wrapped in `if command -v rex …` so hosts without Rex skip
  #   it silently on every prompt. Drop once every host has a Rex client.
  # - Passes --feature-session-naming=false, which stock leaves out (it
  #   defaults to on), to match the SessionStart hook. Keep this.
  #
  # A second UserPromptSubmit hook, rex-tab-label, adds the tab's current label
  # to each prompt, so Claude notices when it no longer fits the task. Without
  # Rex it prints nothing. The `command -v` check covers the time between
  # editing settings.json (live) and the rebuild that installs the script.
  home.file.".claude/skills/rex/SKILL.md".source = ../../home/config/claude/skills/rex/SKILL.md;
}
