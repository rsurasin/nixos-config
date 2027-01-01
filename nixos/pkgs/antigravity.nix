# Antigravity CLI (agy) extras shared by every host (framework, WSL)
{ config, lib, pkgs, pkgs-unstable, inputs, ... }:

let
  # Built with unstable Go: go.mod requires Go >= 1.25.7
  agy-statusline = pkgs-unstable.callPackage ./agy-statusline.nix {
    src = inputs.agy-statusline;
  };

  # Where this repo is checked out on every host. settings.json is linked to the
  # live checkout (not the Nix store) because agy writes back to it (/config,
  # /model, permissions); those edits show up as git diffs here.
  repoDir = "${config.home.homeDirectory}/Development/nixos-config";

  # PreToolUse hook (see below)
  agy-deny-secret-reads = pkgs.writeShellApplication {
    name = "agy-deny-secret-reads";
    runtimeInputs = [ pkgs.coreutils pkgs.jq ];
    text = builtins.readFile ../../home/config/agy/hooks/deny-secret-reads.sh;
  };

  # Rex hooks (see below). `rex` itself comes from the host's PATH.
  agy-rex-context = pkgs.writeShellApplication {
    name = "agy-rex-context";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
      (pkgs.writeShellApplication {
        name = "rex-session-start";
        text = builtins.readFile ../../home/config/claude/hooks/rex-session-start.sh;
      })
      (pkgs.writeShellApplication {
        name = "rex-tab-label";
        runtimeInputs = [ pkgs.jq ];
        text = builtins.readFile ../../home/config/claude/hooks/rex-tab-label.sh;
      })
    ];
    text = builtins.readFile ../../home/config/agy/hooks/rex-context.sh;
  };
  rexHook = event: {
    type = "command";
    command = "${lib.getExe agy-rex-context} ${event}";
    timeout = 5;
  };
in
{
  home.packages = [ agy-statusline ];

  # Needs agy >= 1.5.32: older versions replaced the link with a plain file on
  # every start (tested with 1.6.2: starting leaves the file alone and saving
  # writes through the link).
  #
  # agy also adds every folder you trust to trustedWorkspaces in this file.
  # This repo is public, so check the diff for private project names before
  # committing it.
  #
  # Its permissions mirror home/config/claude/settings.json (autoMode's
  # soft_deny is `ask` here); change both together. agy's rules work
  # differently (tested with 1.6.2):
  # - command(...) matches leading words. `regex:` matches word by word, so
  #   `.+` is one argument, hence a `git push` rule per flag position (up to
  #   four arguments before it). Backslashes don't work in patterns.
  # - read_file(...) takes absolute paths and covers whole folders, but globs
  #   and regex: are silently ignored, so Claude's *.pem and *.key rules have
  #   no equivalent. It doesn't stop shell commands such as `cat` either.
  #   The hook below covers both.
  # - Rules can't be limited to one repo, unlike Claude's autoMode ones.
  home.file.".gemini/antigravity-cli/settings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${repoDir}/home/config/agy/settings.json";

  # Checks every tool call for credential files, for what the read_file deny
  # rules above miss: *.pem and *.key files, and reads through the shell. agy
  # skips a hook that fails, so it adds to those rules and doesn't replace them.
  home.file.".gemini/config/hooks.json".text = builtins.toJSON {
    deny-secret-reads.PreToolUse = [
      {
        matcher = "*";
        hooks = [
          {
            type = "command";
            command = lib.getExe agy-deny-secret-reads;
            timeout = 10;
          }
        ];
      }
    ];

    # Rex context, like Claude Code's hooks (nixos/pkgs/claude.nix): which pane
    # agy runs in, how to name its tab, the current label, and which Rex app each
    # prompt came from.
    rex = {
      SessionStart = [ (rexHook "session-start") ];
      PreInvocation = [ (rexHook "prompt-submit") ];
    };
  };

  # Rex skill, the same stub as Claude Code's.
  # WORKAROUND: `rex skill setup` doesn't support agy. Drop this and the rex
  # hooks above once it does (and Rex has a Linux client, see claude.nix).
  #
  # On WSL `rex` runs the Windows rex.exe, which agy's sandbox hides, so the
  # hook tells agy to run it outside the sandbox. settings.json allows only
  # harmless rex commands: a plain `command(rex)` would let agy type anything
  # into other panes and hosts, past the deny rules.
  home.file.".gemini/config/skills/rex/SKILL.md".source = ../../home/config/claude/skills/rex/SKILL.md;

  # agentic-loop-toolkit plugin (skills and agents), pinned in flake.lock
  # instead of installed with `agy plugin install`. Claude Code installs its own
  # copy from the marketplace in home/config/claude/settings.json, so update
  # both together.
  home.file.".gemini/config/plugins/agentic-loop-toolkit".source = inputs.agentic-loop-toolkit;

  # Remote Control for every interactive session, like Claude Code's
  # remoteControlAtStartup. agy (1.6.2) has no setting for this, only a flag.
  # Each session is its own device in the Antigravity mobile app, with a random
  # name, and the app can show it as having no conversations. Workaround: run
  # /remote-control in the session and open the link it prints on the phone.
  # Subcommands, print mode and scripts run agy unchanged; `command agy` starts
  # a session without it.
  #
  # Not done with `agy remote-control start` plus `sharedServer`: attached
  # sessions run in the daemon's environment, so they lose REX_BLOCK (and the
  # rex hooks above) and anything else set in the terminal, and the shared
  # server resumes every interrupted conversation when it starts.
  programs.fish.functions.agy = {
    description = "Antigravity CLI with Remote Control on";
    body = ''
      set -l remote --remote-control
      if not isatty stdin; or not isatty stdout
          set remote
      else if set -q argv[1]; and not string match -q -- '-*' $argv[1]
          set remote # subcommand
      else if contains -- agentview $argv; or contains -- server $argv
          set remote # subcommand after global flags
      else if string match -qr -- '^--?(p|print|prompt|hub|server|remote-agent|remote-control|h|help|version)(=|$)' $argv
          set remote
      end
      command agy $remote $argv
    '';
  };
}
