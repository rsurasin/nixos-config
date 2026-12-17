# Claude Code SessionStart hook for Rex.
# Packaged as `rex-claude-session-start` by nixos/pkgs/claude.nix, which
# explains why it replaces the stock hook.

# Hosts without a Rex client (framework): tell the user, not Claude.
if ! command -v rex >/dev/null 2>&1; then
  echo '{"systemMessage": "rex is not installed on this host: skipped the Rex SessionStart hook, and the rex skill will not work."}'
  exit 0
fi

# Prints nothing outside a Rex pane.
exec rex __internal session-start --agent claude --feature-session-naming=false
