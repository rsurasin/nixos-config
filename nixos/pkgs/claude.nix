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
}
