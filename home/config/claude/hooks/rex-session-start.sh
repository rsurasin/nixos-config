# SessionStart hook for Rex: Rex's own context, plus per-tab naming.
# Takes the agent's name, claude by default. agy uses it too, through
# home/config/agy/hooks/rex-context.sh.
#
# Packaged as `rex-claude-session-start` by nixos/pkgs/claude.nix, which
# explains why it replaces the stock hook.

# Hosts without a Rex client (framework): tell the user, not Claude.
if ! command -v rex >/dev/null 2>&1; then
  echo '{"systemMessage": "rex is not installed on this host: skipped the Rex SessionStart hook, and the rex skill will not work."}'
  exit 0
fi

# Session naming stays off: the user names sessions, and every agent in a
# session shares its label. Prints nothing outside a Rex pane.
rex __internal session-start --agent "${1:-claude}" --feature-session-naming=false

# Outside a Rex pane there is no tab to name.
[ -n "${REX_BLOCK:-}" ] || exit 0

cat <<'EOF'

Name your Rex tab after your task with `rex window rename LABEL`. Without a
window ID it renames the tab that contains your pane, so it never touches
another agent's tab.

- Do it as part of handling the first request that identifies the work,
  without waiting for the user to ask. A greeting or an empty message doesn't
  give enough context to choose a label.
- First read the tab's current label with `rex window inspect --json`. Rename
  only if it is Rex's default (`Window` followed by 8 hex characters) or a
  label you set earlier in this conversation. Any other label was set by the
  user (Ctrl-a ,) or by another agent sharing the tab: keep it.
- Under the same rule, rename the tab again when your task changes.
- Use two to four lowercase words joined by hyphens that name the task or
  project, such as `fix-login-redirect`. Avoid generic labels such as `claude`.
- Leave the Rex session's label alone unless the user asks: they name it.
- Keep any mention of the rename brief. If it fails, continue with the task.
EOF
