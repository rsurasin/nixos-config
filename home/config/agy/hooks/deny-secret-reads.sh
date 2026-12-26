# agy PreToolUse hook: keep the agent out of credential files.
# Packaged as `agy-deny-secret-reads` by nixos/pkgs/antigravity.nix, which
# explains why agy's own deny rules aren't enough.
#
# Prints a decision only to deny or ask (`force_ask`: agy lets an allow rule or
# auto mode answer a plain `ask`). Printing nothing leaves the call to
# agy's normal permission rules (it does not approve it).
#
# This stops ordinary and accidental reads. A command that hides the path (a
# script that builds the file name, a recursive grep from ~) still gets by.

reply() { # decision, reason
  jq -nc --arg d "$1" --arg r "$2" '{decision: $d, reason: $r}'
  exit 0
}

is_secret_path() {
  case "$1" in
    "$HOME"/.aws | "$HOME"/.aws/*) return 0 ;;
    # Anywhere, so `cd ~ && cat .ssh/id_ed25519` and /mnt/c/Users/… count too
    .ssh | .ssh/* | */.ssh | */.ssh/*) return 0 ;;
    .gnupg | .gnupg/* | */.gnupg | */.gnupg/*) return 0 ;;
    .aws/credentials | .aws/config | */.aws/credentials | */.aws/config) return 0 ;;
    gh/hosts.yml | */gh/hosts.yml) return 0 ;;
    .docker/config.json | */.docker/config.json) return 0 ;;
  esac
  return 1
}

# server.key and *.key, but not a bare .key (as in `jq .key`)
is_key_file() {
  local name="${1##*/}"
  name="${name,,}"
  [[ "$name" == *.pem || "$name" == [!.]*.key ]]
}

payload="$(cat)"
# agy ignores a hook that fails, so ask instead of failing on odd input
if ! fields="$(jq -r '
  (.cwd // ""),
  (.toolCall.args | (.Path // .AbsolutePath // "") | tostring | gsub("\n"; " ")),
  (.toolCall.args | [.CommandLine, .Input] | map(strings) | join("\n"))
' <<<"$payload" 2>/dev/null)"; then
  reply force_ask "The secret-read hook could not read this tool call."
fi
{
  IFS= read -r cwd || true
  IFS= read -r path || true
  command="$(cat)"
} <<<"$fields"
[ -z "$cwd" ] || cd "$cwd" 2>/dev/null || true

blocked="Blocked by the secret-read hook: credential files (SSH, GPG, AWS, gh, Docker, *.pem, *.key) are off limits. Do not work around this; ask the user."

# File tools: check the path as given and with symlinks resolved
if [ -n "$path" ]; then
  path="${path#file://}"
  path="${path/#\~\//$HOME/}"
  for p in "$path" "$(realpath -m -- "$path")"; do
    if is_secret_path "$p" || is_key_file "$p"; then reply deny "$blocked"; fi
  done
fi

[ -n "$command" ] || exit 0

# Shell commands: check every word that could be a path
command="${command//\$\{HOME\}/$HOME}"
command="${command//\$HOME/$HOME}"
shopt -s nullglob dotglob
ask=""
existing=()
while IFS= read -r word; do
  [ -n "$word" ] || continue
  if [ "$word" = "~" ]; then word="$HOME"; fi
  word="${word/#\~\//$HOME/}"
  if is_secret_path "$word"; then reply deny "$blocked"; fi
  if is_key_file "$word"; then
    # A real file (or a glob matching one) is denied. Otherwise it may be code
    # like `obj.key` or a file in another folder, so let the user decide.
    # shellcheck disable=SC2206 # unquoted to expand the glob
    matches=($word)
    if [ -e "$word" ] || [ "${#matches[@]}" -gt 0 ] && [ -e "${matches[0]}" ]; then
      reply deny "$blocked"
    fi
    ask=1
  elif [ -e "$word" ]; then
    existing+=("$word")
  fi
done < <(tr -s "[:space:]\"'\`<>|;&(){}=,:" '\n' <<<"$command")

if [ "${#existing[@]}" -gt 0 ]; then
  while IFS= read -r real; do
    if is_secret_path "$real" || is_key_file "$real"; then reply deny "$blocked"; fi
  done < <(realpath -m -- "${existing[@]}")
fi

if [ -n "$ask" ]; then
  reply force_ask "This command mentions a .pem or .key file, which may be a private key."
fi
