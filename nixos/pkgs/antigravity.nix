# Antigravity CLI (agy) extras shared by every host (framework, WSL)
{ config, pkgs-unstable, inputs, ... }:

let
  # Built with unstable Go: go.mod requires Go >= 1.25.7
  agy-statusline = pkgs-unstable.callPackage ./agy-statusline.nix {
    src = inputs.agy-statusline;
  };

  # Where this repo is checked out on every host. settings.json is linked to the
  # live checkout (not the Nix store) because agy writes back to it (/config,
  # /model, permissions); those edits show up as git diffs here.
  repoDir = "${config.home.homeDirectory}/Development/nixos-config";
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
  home.file.".gemini/antigravity-cli/settings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${repoDir}/home/config/agy/settings.json";

  # agentic-loop-toolkit plugin (skills and agents), pinned in flake.lock
  # instead of installed with `agy plugin install`. Claude Code installs its own
  # copy from the marketplace in home/config/claude/settings.json, so update
  # both together.
  home.file.".gemini/config/plugins/agentic-loop-toolkit".source = inputs.agentic-loop-toolkit;
}
