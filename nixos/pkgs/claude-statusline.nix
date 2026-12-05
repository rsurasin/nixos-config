# Custom two-line statusline for Claude Code
# https://github.com/rsurasin/claude-statusline
#
# `src` is the `claude-statusline` flake input (pinned in flake.lock);
# bump it with `nix flake update claude-statusline`.
{
  lib,
  buildGoModule,
  git,
  src,
}:

buildGoModule {
  pname = "claude-statusline";
  version = "0-unstable-${builtins.substring 0 8 (src.lastModifiedDate or "19700101")}";
  inherit src;

  # No third-party Go dependencies (no go.sum)
  vendorHash = null;

  ldflags = [ "-s" "-w" ];

  # Tests shell out to git and write cache files under $HOME
  nativeCheckInputs = [ git ];
  preCheck = ''
    export HOME=$TMPDIR
  '';

  meta = {
    description = "Two-line ANSI statusline for Claude Code";
    homepage = "https://github.com/rsurasin/claude-statusline";
    mainProgram = "claude-statusline";
    platforms = lib.platforms.unix;
  };
}
