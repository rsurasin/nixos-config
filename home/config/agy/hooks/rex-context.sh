# agy hooks for Rex: the same context Claude Code gets, as agy's hook JSON.
# Packaged as `agy-rex-context` by nixos/pkgs/antigravity.nix, which explains
# why Rex can't set this up itself.
#
# Usage: agy-rex-context session-start|prompt-submit (hook payload on stdin)

inject() { # text for the model
  jq -nc --arg t "$1" '{injectSteps: [{systemMessage: {systemMessage: $t}}]}'
}

payload="$(cat)"

case "${1:-}" in
  session-start)
    # Hosts without a Rex client (framework): tell the user, not the model
    if ! command -v rex >/dev/null 2>&1; then
      jq -nc '{injectSteps: [{systemMessage: {systemMessage: "", metadata: {
        user_markdown: "rex is not installed on this host: skipped the Rex hooks, and the rex skill will not work."
      }}}]}'
      exit 0
    fi
    # Prints nothing outside a Rex pane
    context="$(rex-session-start agy <<<'{}')"
    inject "$context

\`rex\` doesn't work inside the terminal sandbox, where it fails with \"Windows
Rex CLI not found\". Run every \`rex\` command outside the sandbox from the
first try, as its own command, not chained with others."
    ;;
  prompt-submit)
    # agy has no per-prompt hook. PreInvocation runs before every model call,
    # and call 0 is the one right after a prompt.
    if command -v rex >/dev/null 2>&1 &&
      [ "$(jq -r '.invocationNum // 0' <<<"$payload")" = 0 ]; then
      context="$(rex __internal prompt-submit --agent agy --feature-session-naming=false <<<'{}')"
      label="$(rex-tab-label)"
      if [ -n "$context$label" ]; then
        inject "$context
$label"
        exit 0
      fi
    fi
    echo '{}'
    ;;
  *)
    echo "usage: agy-rex-context session-start|prompt-submit" >&2
    exit 2
    ;;
esac
