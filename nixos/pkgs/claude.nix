# Claude Code extras shared by every host (framework, WSL)
{ config, pkgs-unstable, inputs, ... }:

let
  # Built with unstable Go: go.mod requires Go >= 1.25.7
  claude-statusline = pkgs-unstable.callPackage ./claude-statusline.nix {
    src = inputs.claude-statusline;
  };

  # Where this repo is checked out on every host. settings.json is linked to the
  # live checkout (not the Nix store) because Claude Code writes back to it
  # (/config, /model, plugin toggles); those edits show up as git diffs here.
  repoDir = "${config.home.homeDirectory}/Development/nixos-config";
in
{
  home.packages = [ claude-statusline ];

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
  # Its SessionStart hook is in settings.json (JSON has no comments, so it is
  # documented here). WORKAROUND: `rex skill setup` writes it as a bare `rex`
  # command; ours is wrapped in `if command -v rex …` so hosts without Rex
  # (framework) skip it instead of erroring at every session start. They print
  # a {"systemMessage": …} JSON warning instead, which Claude Code shows to the
  # user (plain SessionStart stdout would only go into Claude's context).
  # `rex skill status` may report the hook as changed because of this. Restore
  # the stock hook once every host has a Rex client.
  home.file.".claude/skills/rex/SKILL.md".source = ../../home/config/claude/skills/rex/SKILL.md;
}
