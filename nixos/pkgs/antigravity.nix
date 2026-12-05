# Antigravity CLI (agy) extras shared by every host (framework, WSL)
{ config, lib, pkgs, pkgs-unstable, inputs, ... }:

let
  # Built with unstable Go: go.mod requires Go >= 1.25.7
  agy-statusline = pkgs-unstable.callPackage ./agy-statusline.nix {
    src = inputs.agy-statusline;
  };

  settings = "${config.home.homeDirectory}/.gemini/antigravity-cli/settings.json";
  statusLine = builtins.toJSON {
    type = "command";
    command = "agy-statusline"; # found on PATH, like claude-statusline
  };
in
{
  home.packages = [ agy-statusline ];

  # WORKAROUND: settings.json can't be linked into this repo the way Claude
  # Code's is (nixos/pkgs/claude.nix). agy rewrites the file every time it
  # starts by replacing it, which turns a symlink back into a plain file
  # (tested with agy 2026-12-05), and it keeps its own state there
  # (trustedWorkspaces). So set only the statusLine key on each switch and
  # leave the rest of the file to agy. Switch to a symlink if agy starts
  # writing through links, or to a Nix-managed file if it moves its state
  # elsewhere.
  home.activation.agyStatusLine = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    settings=${lib.escapeShellArg settings}
    sl=${lib.escapeShellArg statusLine}
    jq=${pkgs.jq}/bin/jq
    if [ ! -s "$settings" ]; then
      run install -D -m 600 <($jq -n --argjson sl "$sl" '{statusLine: $sl}') "$settings"
    elif ! $jq empty "$settings" 2> /dev/null; then
      warnEcho "agy-statusline: $settings is not valid JSON; statusLine not set"
    elif ! $jq -e --argjson sl "$sl" '.statusLine == $sl' "$settings" > /dev/null; then
      # Read the whole file before install replaces it
      new="$($jq --argjson sl "$sl" '.statusLine = $sl' "$settings")"
      run install -m 600 <(printf '%s\n' "$new") "$settings"
    fi
  '';
}
