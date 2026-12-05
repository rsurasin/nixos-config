# Custom two-line statusline for the Antigravity CLI (agy)
# https://github.com/rsurasin/agy-statusline
#
# `src` is the `agy-statusline` flake input (pinned in flake.lock). It is a
# tarball of one commit, not a git checkout (see the WORKAROUND in flake.nix),
# so bump it by changing the commit in its URL.
{
  lib,
  buildGoModule,
  git,
  src,
}:

buildGoModule {
  pname = "agy-statusline";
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
    description = "Two-line ANSI statusline for the Antigravity CLI (agy)";
    homepage = "https://github.com/rsurasin/agy-statusline";
    mainProgram = "agy-statusline";
    platforms = lib.platforms.unix;
  };
}
