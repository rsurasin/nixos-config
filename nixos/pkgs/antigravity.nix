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
  };

  # agentic-loop-toolkit plugin (skills and agents), pinned in flake.lock
  # instead of installed with `agy plugin install`. Claude Code installs its own
  # copy from the marketplace in home/config/claude/settings.json, so update
  # both together.
  home.file.".gemini/config/plugins/agentic-loop-toolkit".source = inputs.agentic-loop-toolkit;
}
