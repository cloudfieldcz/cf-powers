# shellcheck shell=bash disable=SC2034,SC2059
# Shared functions of emit-event, read-inbox and ask-question. Source this file
# from bash. The contract is docs/fabriika-contract.md.
#
# Every function reports a failure only through its exit status. The callers
# turn that into a silent exit 0, because a writer never stops an agent.

# Byte semantics: [A-Z] ranges stay ASCII, and UTF-8 passes through unchanged.
LC_ALL=C
export LC_ALL

fab_ts() { date -u +%Y-%m-%dT%H:%M:%SZ; }

# The pattern alone accepts "." and "..", which are paths.
fab_valid_id() {
  case "$1" in ''|.|..|*[!A-Za-z0-9._-]*) return 1 ;; esac
}

# True for a JSON integer that a double holds exactly.
fab_is_int() {
  [ "${#1}" -le 16 ] && [[ "$1" =~ ^-?(0|[1-9][0-9]{0,14})$ ]]
}

fab_is_positive_int() { fab_is_int "$1" && [ "$1" -gt 0 ]; }

# Set FAB_LIST to the valid issue numbers of a comma list: "916,#917" gives 916,917.
fab_int_list() {
  local items item
  FAB_LIST=""
  IFS=', ' read -r -a items <<< "$1"
  for item in ${items[@]+"${items[@]}"}; do
    item=${item#\#}
    fab_is_positive_int "$item" && FAB_LIST="${FAB_LIST:+$FAB_LIST,}$item"
  done
  return 0
}

# Print the contract folder: FABRIIKA_DIR, or the nearest .fabriika/ above the
# working directory. Walk-up skips a folder of another user: its inbox could
# steer this agent from a shared parent such as /tmp.
fab_dir() {
  local d
  if [ -n "${FABRIIKA_DIR:-}" ]; then
    case "$FABRIIKA_DIR" in
      /*|[A-Za-z]:*) printf '%s\n' "$FABRIIKA_DIR"; return 0 ;;
      *) return 1 ;;
    esac
  fi
  d=$(pwd)
  while :; do
    if [ -d "$d/.fabriika" ] && [ -O "$d/.fabriika" ]; then
      printf '%s\n' "${d%/}/.fabriika"
      return 0
    fi
    case "$d" in ''|/|[A-Za-z]:) return 1 ;; esac
    d=${d%/*}
    d=${d:-/}
  done
}

# Set FAB_JSON to $1 as a quoted JSON string. A variable instead of stdout
# keeps trailing newlines and saves a subshell for each value.
fab_json() {
  local v=$1 i c u
  v=${v//\\/\\\\}
  v=${v//\"/\\\"}
  case "$v" in
    *[[:cntrl:]]*)
      v=${v//$'\n'/\\n}
      v=${v//$'\t'/\\t}
      v=${v//$'\r'/\\r}
      for ((i = 1; i < 32; i++)); do
        printf -v u '\\x%02x' "$i"
        printf -v c "$u"
        printf -v u '\\u%04x' "$i"
        v=${v//"$c"/"$u"}
      done
      ;;
  esac
  FAB_JSON="\"$v\""
}

# Create file $1 with content $2. Fail if it exists. The hard link makes the
# file appear complete and makes two writers of one name exclude each other.
fab_create() {
  local tmp="${1%/*}/.tmp.$$.${RANDOM}" rc=0
  mkdir -p "${1%/*}" && printf '%s\n' "$2" > "$tmp" || return 1
  ln "$tmp" "$1" || rc=1
  rm -f "$tmp"
  return "$rc"
}
