# shellcheck shell=bash disable=SC1007,SC2034
# Shared functions of emit-event, read-inbox and ask-question. Source this file
# from bash. The contract is docs/fabriika-contract.md.
#
# Every function reports a failure only through its exit status. The callers
# turn that into a silent exit 0, because a writer never stops an agent.

# Byte semantics: [A-Z] ranges stay ASCII, and UTF-8 passes through unchanged.
LC_ALL=C
export LC_ALL

# Questions and events hold paths, session ids and free text.
umask 077

fab_ts() { date -u +%Y-%m-%dT%H:%M:%SZ; }

# The pattern alone accepts "." and "..", which are paths.
fab_valid_id() {
  case "$1" in ''|.|..|*[!A-Za-z0-9._-]*) return 1 ;; esac
}

# A run slug names a folder and goes into prompts: no leading dot, at most 128
# characters. hooks/session-start repeats this rule.
fab_valid_run() {
  case "$1" in .*) return 1 ;; esac
  fab_valid_id "$1" && [ "${#1}" -le 128 ]
}

# Set FAB_ROLE to $FABRIIKA_ROLE. Unset or empty means no role. Fail when the
# value is set but is not a role word: the caller then handles nothing, because
# a wrong spelling must not give the view of a session without a role.
fab_role() {
  FAB_ROLE=${FABRIIKA_ROLE:-}
  [ -z "$FAB_ROLE" ] || [[ "$FAB_ROLE" =~ ^[a-z][a-z0-9-]{0,31}$ ]]
}

# Print the role of the session that asked question file $1. ask-question writes
# the role right after the id. A question without a role is of the orchestrator.
fab_question_role() {
  local head="" pattern='^\{"v":1,"id":"[A-Za-z0-9._-]+","role":"([a-z][a-z0-9-]*)"'
  [ -f "$1" ] && [ ! -L "$1" ] && IFS= read -r -n 300 head < "$1"
  if [[ "$head" =~ $pattern ]]; then
    printf '%s\n' "${BASH_REMATCH[1]}"
  else
    echo orchestrator
  fi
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

# True when $1 is a folder that this user owns and that no one else
# can write. An access control list is not visible here.
fab_private() {
  [ -d "$1" ] && [ ! -L "$1" ] && [ -O "$1" ] \
    && [ -z "$(find "$1" -prune \( -perm -020 -o -perm -002 \) -print 2>&1)" ]
}

# Make sure that $1, one level below an existing folder, is a real folder. Create
# first and look afterwards: a test before the mkdir can see the folder absent
# and then present, when another writer creates it. mkdir does not follow a link.
fab_make_dir() {
  mkdir "$1" 2>/dev/null
  [ -d "$1" ] && [ ! -L "$1" ]
}

# True when git tracks nothing at or below $1. A clone can bring such files, and
# they could steer the agent or send its writes elsewhere. Without an answer
# from git inside a repository, the result is false.
fab_untracked() {
  (
    # The environment can point git at another repository or change pathspecs.
    # shellcheck disable=SC2086
    unset ${!GIT_@}
    parent=$(CDPATH= cd -P -- "${1%/*}/" && pwd) || exit 1
    if prefix=$(git -C "$parent" rev-parse --show-prefix); then
      name=${1##*/}
      # icase folds ASCII only. APFS also maps the Kelvin sign U+212A to k.
      tracked=$(git -C "$parent" -c core.fsmonitor=false ls-files -- \
        ":(top,icase,literal)$prefix$name" \
        ":(top,icase,literal)$prefix${name//k/$'\342\204\252'}") || exit 1
      [ -z "$tracked" ]
      exit
    fi
    while :; do
      [ ! -e "$parent/.git" ] || exit 1
      case "$parent" in ''|/|[A-Za-z]:) exit 0 ;; esac
      parent=${parent%/*}
    done
  ) 2>/dev/null
}

# Set FAB_DIR to the contract folder: FABRIIKA_DIR, or the nearest .fabriika/
# above the working directory. Fail when there is none. Also fail when the
# folder is not safe to use, and set FAB_WHY to the reason.
fab_dir() {
  local d name sub
  FAB_DIR="" FAB_WHY=""
  if [ -n "${FABRIIKA_DIR:-}" ]; then
    d=$FABRIIKA_DIR
    while [ "$d" != / ] && [ "${d%/}" != "$d" ]; do d=${d%/}; done
    case "$d" in
      /?*|[A-Za-z]:?*) ;;
      *) FAB_WHY="FABRIIKA_DIR is not an absolute path"; return 1 ;;
    esac
  else
    d=$(pwd)
    until [ -e "$d/.fabriika" ] || [ -L "$d/.fabriika" ]; do
      case "$d" in ''|/|[A-Za-z]:) return 1 ;; esac
      d=${d%/*}
    done
    d="$d/.fabriika"
    # The glob reads the real name. A file system can map another spelling to it.
    for name in "${d%/*}"/.fabriik[a]; do :; done
    [ "$name" = "$d" ] || { FAB_WHY="the folder name is not exactly .fabriika"; return 1; }
  fi
  if [ -e "$d" ] || [ -L "$d" ]; then
    [ ! -L "$d" ] || { FAB_WHY="$d is a symbolic link"; return 1; }
    for sub in "$d" "$d/inbox" "$d/inbox/ack" "$d/answers" "$d/answers/ack" \
      "$d/questions" "$d/runs"; do
      [ "$sub" = "$d" ] || [ -e "$sub" ] || [ -L "$sub" ] || continue
      fab_private "$sub" \
        || { FAB_WHY="$sub is not a folder that only its owner, you, can write (chmod go-w)"; return 1; }
    done
    fab_untracked "$d" \
      || { FAB_WHY="$d has files tracked by git, or git cannot tell"; return 1; }
  fi
  FAB_DIR=$d
}

# Filter stdin byte by byte in one pass and print it for printf %b. Invalid
# UTF-8 becomes U+FFFD. Mode json escapes for a JSON string. Mode clean turns
# tab and newline into a space, and drops the characters that can change how the
# text is displayed: C0 and C1 controls, bidirectional controls, U+2028, U+2029.
fab_filter() {
  od -An -v -tu1 | awk -v mode="$1" '
    function raw(b) { return sprintf("\\0%03o", b) }
    function char(c) {
      if (mode == "clean" && ((c >= 128 && c < 160) || c == 1564 || c == 8206 || c == 8207 \
        || (c >= 8232 && c <= 8238) || (c >= 8294 && c <= 8297))) return
      printf "%s", pending
    }
    function bad() { printf "%s", "\\0357\\0277\\0275"; need = 0 }
    function byte(b) {
      if (need > 0) {
        if (b >= low && b <= high) {
          pending = pending raw(b); code = code * 64 + b - 128
          low = 128; high = 191
          if (--need == 0) char(code)
          return
        }
        bad()
      }
      if (b < 128) {
        if (b == 92) printf "%s", (mode == "json" ? "\\\\\\\\" : "\\\\")
        else if (b == 34 && mode == "json") printf "%s", "\\\\\""
        else if (b >= 32 && (b < 127 || mode == "json")) printf "%s", (b == 127 ? raw(b) : ascii[b])
        else if (mode == "json") printf "\\\\u%04x", b
        else if (b == 9 || b == 10 || b == 13) printf " "
        return
      }
      pending = raw(b); low = 128; high = 191
      if (b >= 194 && b <= 223) { need = 1; code = b - 192 }
      else if (b >= 224 && b <= 239) {
        need = 2; code = b - 224
        if (b == 224) low = 160
        if (b == 237) high = 159
      }
      else if (b >= 240 && b <= 244) {
        need = 3; code = b - 240
        if (b == 240) low = 144
        if (b == 244) high = 143
      }
      else bad()
    }
    BEGIN { for (i = 32; i < 127; i++) ascii[i] = sprintf("%c", i) }
    { for (i = 1; i <= NF; i++) byte($i + 0) }
    END { if (need > 0) bad() }'
}

# Set FAB_JSON to $1 as a quoted JSON string.
fab_json() {
  case "$1" in
    *[!\ -~]*|*[\"\\]*)
      printf -v FAB_JSON '%b' "$(printf '%s' "$1" | fab_filter json)"
      FAB_JSON="\"$FAB_JSON\""
      ;;
    *) FAB_JSON="\"$1\"" ;;
  esac
}

# Create file $1 with content $2. Fail if it exists. The hard link makes the
# file appear complete and makes two writers of one name exclude each other.
# The parent of the file's folder must exist.
fab_create() {
  local dir=${1%/*} tmp rc=0
  tmp="$dir/.tmp.$$.$RANDOM"
  fab_make_dir "$dir" && [ ! -e "$1" ] && [ ! -L "$1" ] || return 1
  # noclobber opens with O_EXCL, so a planted link is not followed.
  (set -C; printf '%s\n' "$2" > "$tmp") || return 1
  ln "$tmp" "$1" || rc=1
  rm -f "$tmp"
  return "$rc"
}
