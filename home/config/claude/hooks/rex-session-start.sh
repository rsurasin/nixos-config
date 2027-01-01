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

Keep your Rex tab named after the task you're working on. The user relies on
this instead of naming tabs by hand, so do it without being asked.

- Each prompt shows the tab's current label as `Rex tab label: "..."`. If it's
  missing, read it with `rex window inspect --json`.
- If the label doesn't describe your task, rename the tab with
  `rex window rename LABEL`, whoever set the old label: it is usually left over
  from earlier work. If it already fits, keep it, even if you would have worded
  it differently.
- Do it as part of handling the first request that identifies the work, and
  again when you move on to a different task. A follow-up or a step within the
  same task isn't a new one. A greeting or an empty message doesn't give enough
  context to choose a label.
- Use two to four lowercase words joined by hyphens that name the task or
  project, such as `fix-login-redirect`. Avoid generic labels such as `claude`.
- Don't pass a window ID: without one, Rex renames the tab that contains your
  pane and never touches another tab.
- If you know another agent is working in a pane of the same tab, keep a label
  that describes its task. If you are a subagent, leave the tab alone.
- Leave the Rex session's label alone unless the user asks: they name it, often
  after the tab. So when you rename the tab, mention the new label in a few
  words. If the rename fails, continue with the task.
EOF
