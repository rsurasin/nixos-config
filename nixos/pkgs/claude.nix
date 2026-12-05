# Claude Code extras shared by every host (framework, WSL)
{ pkgs-unstable, inputs, ... }:

let
  # Built with unstable Go: go.mod requires Go >= 1.25.7
  claude-statusline = pkgs-unstable.callPackage ./claude-statusline.nix {
    src = inputs.claude-statusline;
  };
in
{
  home.packages = [ claude-statusline ];
}
