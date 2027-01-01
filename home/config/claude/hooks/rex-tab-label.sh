# Prompt hook for Rex: shows the agent its tab's current label, so it can tell
# when the label no longer fits the task. The naming rules are in
# rex-session-start.sh. agy uses it too, through
# home/config/agy/hooks/rex-context.sh.
#
# Packaged as `rex-tab-label` by nixos/pkgs/claude.nix.

# No tab to name without a Rex client or outside a Rex pane
command -v rex >/dev/null 2>&1 || exit 0
[ -n "${REX_BLOCK:-}" ] || exit 0

# The label is only a hint, so a failing `rex` must not get in a prompt's way
label="$(rex window inspect --json </dev/null 2>/dev/null | jq -c '.label // empty')" || exit 0
[ -n "$label" ] || exit 0

echo "Rex tab label: $label. If it doesn't describe the task you're working on, rename the tab."
