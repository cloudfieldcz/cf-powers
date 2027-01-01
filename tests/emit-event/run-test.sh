#!/usr/bin/env bash
# Tests for the event contract scripts: emit-event, read-inbox, ask-question.
#
# Each scenario runs in a throwaway directory. Scripts run through bash, as the
# skills instruct. JSON is checked with python3 or node when one exists.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
EMIT="${REPO_ROOT}/bin/emit-event"
INBOX="${REPO_ROOT}/bin/read-inbox"
ASK="${REPO_ROOT}/bin/ask-question"

WORK="$(cd "$(mktemp -d)" && pwd -P)"
cleanup() { chmod -R u+w "${WORK}" 2>/dev/null || true; rm -rf "${WORK}"; }
trap cleanup EXIT
unset FABRIIKA_DIR FABRIIKA_RUN FABRIIKA_UNIT CLAUDE_CODE_SESSION_ID

fail() { echo "FAIL: $1" >&2; exit 1; }

if command -v python3 >/dev/null 2>&1; then JSON=python3
elif command -v node >/dev/null 2>&1; then JSON=node
else JSON=""; echo "SKIP: JSON assertions (no python3 or node)"; fi

# json_eq FILE LINE PATH EXPECTED_JSON: compare one value of one JSON line.
# A missing path gives null. LINE 0 parses the whole file as one document.
json_eq() {
  local got
  case "${JSON}" in
    python3) got="$(python3 -c '
import json, sys
text = open(sys.argv[1], encoding="utf-8", newline="").read()
n = int(sys.argv[2])
doc = json.loads(text if n == 0 else text.split("\n")[n - 1])
for key in sys.argv[3].split("."):
    doc = doc.get(key) if isinstance(doc, dict) else None
want = json.loads(sys.argv[4])
print("ok" if type(doc) is type(want) and doc == want else "got " + json.dumps(doc))
' "$1" "$2" "$3" "$4")" || got="not JSON" ;;
    node) got="$(node -e '
const [file, n, path, want] = process.argv.slice(1);
const text = require("fs").readFileSync(file, "utf8");
let doc = JSON.parse(+n === 0 ? text : text.split("\n")[n - 1]);
for (const key of path.split(".")) doc = doc?.[key] ?? null;
const got = JSON.stringify(doc);
console.log(got === JSON.stringify(JSON.parse(want)) ? "ok" : "got " + got);
' "$1" "$2" "$3" "$4")" || got="not JSON" ;;
    *) return 0 ;;
  esac
  [ "${got}" = ok ] || fail "$1:$2 $3: want $4, ${got}"
}

# all_json FILE: every line parses and carries the required envelope.
all_json() {
  local n i
  n="$(wc -l < "$1" | tr -d ' ')"
  for i in $(seq 1 "${n}"); do json_eq "$1" "${i}" v 1; done
}

# silent DIR CMD...: run in DIR, require exit 0 and no output at all.
silent() {
  local dir=$1 out rc=0
  shift
  out="$(cd "${dir}" && "$@" 2>&1)" || rc=$?
  [ "${rc}" -eq 0 ] || fail "exit ${rc}, want 0: $*"
  [ -z "${out}" ] || fail "output '${out}' from: $*"
}

# --- emit1: no config is a silent no-op --------------------------------------
mkdir -p "${WORK}/plain/sub"
silent "${WORK}/plain/sub" bash "${EMIT}" run.started run=m1
silent "${WORK}/plain/sub" bash "${EMIT}" --check
[ -z "$(find "${WORK}/plain" -type f)" ] || fail "no-config run wrote a file"
echo "PASS: emit1 no config"

# --- emit2: walk-up from a nested folder that is not a git repository --------
P="${WORK}/product"
mkdir -p "${P}/.fabriika" "${P}/repo/src/deep"
silent "${P}/repo/src/deep" env CLAUDE_CODE_SESSION_ID=s-1 bash "${EMIT}" unit.dispatched \
  run=m11 unit=U14a issues=916,917 agent=ctl-u14a model=opus
E="${P}/.fabriika/runs/m11/events.jsonl"
[ "$(wc -l < "${E}" | tr -d ' ')" = 1 ] || fail "want one line"
grep -qE '"ts":"[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z"' "${E}" || fail "ts: $(cat "${E}")"
json_eq "${E}" 1 v 1
json_eq "${E}" 1 run '"m11"'
json_eq "${E}" 1 type '"unit.dispatched"'
json_eq "${E}" 1 unit '"U14a"'
json_eq "${E}" 1 issues '[916,917]'
json_eq "${E}" 1 agent '"ctl-u14a"'
json_eq "${E}" 1 session '"s-1"'
json_eq "${E}" 1 data.model '"opus"'
[ "$(cd "${P}/repo" && bash "${EMIT}" --check)" = "fabriika: ${P}/.fabriika" ] || fail "--check output"
echo "PASS: emit2 walk-up and envelope"

# --- emit3: linked git worktree below the product folder ---------------------
G="${P}/gitrepo"
mkdir -p "${G}"
( cd "${G}" && git init -q && git config user.email t@example.com && git config user.name t \
  && git config commit.gpgsign false && git commit -q --allow-empty -m init \
  && git worktree add -q "${P}/wt/feature" -b feature 2>/dev/null )
silent "${P}/wt/feature" bash "${EMIT}" heartbeat run=wt
[ -s "${P}/.fabriika/runs/wt/events.jsonl" ] || fail "worktree did not find the product folder"
echo "PASS: emit3 worktree"

# --- emit4: FABRIIKA_DIR wins, and the script creates it ---------------------
D="${WORK}/explicit dir/.fabriika"
silent "${P}" env FABRIIKA_DIR="${D}" bash "${EMIT}" heartbeat run=x
[ -s "${D}/runs/x/events.jsonl" ] || fail "FABRIIKA_DIR ignored"
[ ! -e "${P}/.fabriika/runs/x" ] || fail "FABRIIKA_DIR did not win over walk-up"
# A relative value would scatter folders over the working directories.
silent "${WORK}/plain" env FABRIIKA_DIR=rel bash "${EMIT}" heartbeat run=x
[ ! -e "${WORK}/plain/rel" ] || fail "relative FABRIIKA_DIR accepted"
echo "PASS: emit4 FABRIIKA_DIR"

export FABRIIKA_DIR="${WORK}/fab"
R="${FABRIIKA_DIR}/runs"

# --- emit5: run and unit defaults --------------------------------------------
silent "${WORK}" bash "${EMIT}" heartbeat
json_eq "${R}/default/events.jsonl" 1 run '"default"'
silent "${WORK}" env FABRIIKA_RUN=envrun FABRIIKA_UNIT=U9 bash "${EMIT}" heartbeat default_run=ignored
json_eq "${R}/envrun/events.jsonl" 1 unit '"U9"'
silent "${WORK}" bash "${EMIT}" heartbeat "default_run=my plan"
json_eq "${R}/my-plan/events.jsonl" 1 run '"my-plan"'
echo "PASS: emit5 run and unit defaults"

# --- emit6: bad arguments write nothing and exit 0 ---------------------------
before="$(find "${WORK}" -type f | sort)"
silent "${WORK}" bash "${EMIT}"
silent "${WORK}" bash "${EMIT}" run=m1
silent "${WORK}" bash "${EMIT}" "Bad Type" run=m1
silent "${WORK}" bash "${EMIT}" a.b.c run=m1
for bad in "../escape" "a/b" ".." "." "a b" "č" $'a\nb'; do
  silent "${WORK}" bash "${EMIT}" heartbeat "run=${bad}"
done
[ "$(find "${WORK}" -type f | sort)" = "${before}" ] || fail "a bad argument wrote a file"
echo "PASS: emit6 bad arguments"

# --- emit7: types ------------------------------------------------------------
silent "${WORK}" bash "${EMIT}" fix.round run=types 'issue=#12' round=2 max=5 step=fix milestone=11 \
  epic=E4 parent=orchestrator addressed=3 open=-1 zero=0 padded=007 yes=true no=false word=truex \
  long=12345678901234567890 empty= loose "bad key=1" v=9 ts=never type=evil
F="${R}/types/events.jsonl"
json_eq "${F}" 1 v 1
json_eq "${F}" 1 type '"fix.round"'
json_eq "${F}" 1 issue 12
json_eq "${F}" 1 round 2
json_eq "${F}" 1 max 5
json_eq "${F}" 1 step '"fix"'
json_eq "${F}" 1 milestone '"11"'
json_eq "${F}" 1 parent '"orchestrator"'
json_eq "${F}" 1 data '{"addressed":3,"open":-1,"zero":0,"padded":"007","yes":true,"no":false,"word":"truex","long":"12345678901234567890"}'
# An envelope value that breaks the schema is left out; the event survives.
silent "${WORK}" bash "${EMIT}" fix.round run=types issue=abc round=0 max=-1 step=nonsense 'issues=1,x,0,#3'
for key in issue round max step data; do json_eq "${F}" 2 "${key}" null; done
json_eq "${F}" 2 issues '[1,3]'
echo "PASS: emit7 types"

# --- emit8: escaping ---------------------------------------------------------
silent "${WORK}" bash "${EMIT}" unit.blocked run=esc \
  reason=$'say "hi" & \\back\\ /slash\n\ttab\r\x01\x1f\x7f end' \
  czech='Příliš žluťoučký kůň 🐎 $(id) `id` %s %d' 'eq=a=b=c' 'agent=q"\'
F="${R}/esc/events.jsonl"
[ "$(wc -l < "${F}" | tr -d ' ')" = 1 ] || fail "a newline split the event"
json_eq "${F}" 1 data.reason '"say \"hi\" & \\back\\ /slash\n\ttab\r\u0001\u001f\u007f end"'
json_eq "${F}" 1 data.czech '"Příliš žluťoučký kůň 🐎 $(id) `id` %s %d"'
json_eq "${F}" 1 data.eq '"a=b=c"'
json_eq "${F}" 1 agent '"q\"\\"'
echo "PASS: emit8 escaping"

# --- emit9: unwritable folder, missing tools, closed stdout --------------------
if [ "$(id -u)" -ne 0 ]; then
  mkdir -p "${WORK}/ro"; chmod 555 "${WORK}/ro"
  silent "${WORK}" env FABRIIKA_DIR="${WORK}/ro" bash "${EMIT}" heartbeat run=m1
  mkdir -p "${R}/locked"; : > "${R}/locked/events.jsonl"; chmod 444 "${R}/locked/events.jsonl"
  silent "${WORK}" bash "${EMIT}" heartbeat run=locked
  [ ! -s "${R}/locked/events.jsonl" ] || fail "wrote a read-only file"
fi
: > "${WORK}/a-file"
silent "${WORK}" env FABRIIKA_DIR="${WORK}/a-file" bash "${EMIT}" heartbeat run=m1
rc=0; bash "${EMIT}" heartbeat run=closed >&- 2>&- <&- || rc=$?
[ "${rc}" -eq 0 ] || fail "closed descriptors: exit ${rc}"
echo "PASS: emit9 write failures"

# --- emit10: 20 parallel writers, lines larger than one pipe buffer ----------
pad="$(printf '%09000d' 0)"
for i in $(seq 1 20); do bash "${EMIT}" unit.returned run=par "unit=U${i}" "pad=x${pad}" & done
wait
F="${R}/par/events.jsonl"
[ "$(wc -l < "${F}" | tr -d ' ')" = 20 ] || fail "parallel: $(wc -l < "${F}") lines, want 20"
all_json "${F}"
[ "$(grep -o '"unit":"U[0-9]*"' "${F}" | sort -u | wc -l | tr -d ' ')" = 20 ] || fail "parallel: lost a unit"
echo "PASS: emit10 parallel writers"

# --- emit11: no exec bit, and a missing library is silent --------------------
mkdir -p "${WORK}/nox"
cp "${EMIT}" "${WORK}/nox/"
chmod -x "${WORK}/nox/emit-event"
silent "${WORK}" bash "${WORK}/nox/emit-event" heartbeat run=nolib
[ ! -e "${R}/nolib" ] || fail "wrote without the library"
cp "${REPO_ROOT}/bin/fabriika-lib.sh" "${WORK}/nox/"
silent "${WORK}" bash "${WORK}/nox/emit-event" heartbeat run=nox
[ -s "${R}/nox/events.jsonl" ] || fail "no exec bit: no event"
echo "PASS: emit11 no exec bit"

#NEXT
echo "ALL PASS"
