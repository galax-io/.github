#!/usr/bin/env bash
#
# verified-demo_test.sh — tests for verified-demo.sh.
#
# A stub `gh` answers from files of the case: the canary runs, and the files of the commit asked for that hold versions.
# Hermetic: no network, no credentials.

set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

pass=0
fail=0
ok() {
  printf '  ✓ %s\n' "$1"
  pass=$((pass + 1))
}
bad() {
  printf '  ✗ %s\n     %s\n' "$1" "$2"
  fail=$((fail + 1))
}

mkdir "$tmp/bin"
cat >"$tmp/bin/gh" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$STUB_DIR/calls"
case "$*" in
*actions/workflows/canary.yml/runs*)
  [ -f "$STUB_DIR/runs.json" ] || { echo "gh: HTTP 502" >&2; exit 1; }
  cat "$STUB_DIR/runs.json" ;;
*contents/project/Dependencies.scala*)
  [ -f "$STUB_DIR/deps.scala" ] || { echo "gh: HTTP 404" >&2; exit 1; }
  cat "$STUB_DIR/deps.scala" ;;
*contents/docker-compose.yml*)
  [ -f "$STUB_DIR/compose.yml" ] || { echo "gh: HTTP 404" >&2; exit 1; }
  cat "$STUB_DIR/compose.yml" ;;
*) echo "unexpected: $*" >&2; exit 1 ;;
esac
STUB
chmod +x "$tmp/bin/gh"

A=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
B=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb

# run <created_at> <commit> <status> <conclusion|null> [event] [attempt] [branch]
run() {
  jq -cn --arg at "$1" --arg sha "$2" --arg status "$3" --arg conclusion "$4" --arg event "${5:-push}" \
    --argjson attempt "${6:-1}" --arg branch "${7:-main}" \
    '{created_at: $at, head_sha: $sha, status: $status, conclusion: (if $conclusion == "null" then null else $conclusion end),
      event: $event, run_attempt: $attempt, head_branch: $branch, html_url: "https://example.invalid/run/\($at)"}'
}

good_deps() {
  cat <<'SCALA'
  lazy val picatinny = Seq("org.galaxio" %% "gatling-picatinny" % "1.31.0")
    "org.galaxio" %% "gatling-jdbc-plugin" % "1.8.0" % Test,
    "org.galaxio" %% "gatling-kafka-plugin" % "2.2.0" % Test,
    ("org.galaxio" %% "gatling-amqp-plugin" % "1.4.0" % Test).excludeAll(ExclusionRule("io.netty")),
SCALA
}

good_compose() {
  cat <<'YAML'
  # image: galaxioteam/gatling-sbt-runtime:17-0.10.0
  runner:
    image: galaxioteam/gatling-sbt-runtime:17-0.11.0
YAML
}

# check <name> <code> <stdout> <stderr part> <run>...
check() {
  local name="$1" code="$2" out="$3" err="$4" got rc
  shift 4
  export STUB_DIR="$tmp/case"
  rm -rf "$STUB_DIR"
  mkdir "$STUB_DIR"
  printf '%s\n' "$@" | jq -s '{workflow_runs: .}' >"$STUB_DIR/runs.json"
  if [ -n "${DEPS:-}" ]; then printf '%s\n' "$DEPS"; else good_deps; fi >"$STUB_DIR/deps.scala"
  if [ -n "${COMPOSE:-}" ]; then printf '%s\n' "$COMPOSE"; else good_compose; fi >"$STUB_DIR/compose.yml"
  case "${BREAK:-}" in
  runs) rm "$STUB_DIR/runs.json" ;;
  json) echo '<html>' >"$STUB_DIR/runs.json" ;;
  deps) rm "$STUB_DIR/deps.scala" ;;
  compose) rm "$STUB_DIR/compose.yml" ;;
  esac
  got="$(PATH="$tmp/bin:$PATH" bash "$here/verified-demo.sh" 2>"$STUB_DIR/err")"
  rc=$?
  if [ "$rc" != "$code" ]; then
    bad "$name" "exit $rc, not $code: $(cat "$STUB_DIR/err")"
  elif [ "$got" != "$out" ]; then
    bad "$name" "stdout is '$got', not '$out'"
  elif [ -n "$err" ] && ! grep -qF -- "$err" "$STUB_DIR/err"; then
    bad "$name" "stderr has no '$err': $(cat "$STUB_DIR/err")"
  else
    ok "$name"
  fi
}

check "a green latest run gives its commit" 0 "$A" "" "$(run 2026-01-02 "$A" completed success)"
if grep -qF "ref=$A" "$STUB_DIR/calls"; then ok "the versions are read at that commit"; else bad "the versions are read at that commit" "$(cat "$STUB_DIR/calls")"; fi
if grep -F 'canary.yml/runs' "$STUB_DIR/calls" | grep -qF 'branch=main'; then ok "only runs on main are asked for"; else bad "only runs on main are asked for" "$(cat "$STUB_DIR/calls")"; fi
check "green after red gives the green commit" 0 "$B" "" \
  "$(run 2026-01-03 "$B" completed success)" "$(run 2026-01-02 "$A" completed failure)"
check "a first run in progress leaves the green commit before it" 0 "$A" "" \
  "$(run 2026-01-03 "$B" in_progress null)" "$(run 2026-01-02 "$A" completed success)"
check "a first run cancelled leaves the green commit before it" 0 "$A" "" \
  "$(run 2026-01-03 "$B" completed cancelled)" "$(run 2026-01-02 "$A" completed success)"
check "a red latest run refuses and names the run" 3 "" "failure https://example.invalid/run/2026-01-03" \
  "$(run 2026-01-03 "$B" completed failure)" "$(run 2026-01-02 "$A" completed success)"
check "a run that timed out refuses" 3 "" "timed_out" "$(run 2026-01-03 "$B" completed timed_out)"
check "a red nightly on the commit that was green refuses" 3 "" "failure" \
  "$(run 2026-01-03 "$A" completed failure schedule)" "$(run 2026-01-02 "$A" completed success)"
check "a green run of a pull request does not lift the refusal" 3 "" "failure" \
  "$(run 2026-01-04 "$B" completed success pull_request 1 feature)" "$(run 2026-01-03 "$A" completed failure)"
check "a green run on another branch does not lift the refusal" 3 "" "failure" \
  "$(run 2026-01-04 "$B" completed success workflow_dispatch 1 feature)" "$(run 2026-01-03 "$A" completed failure)"
check "a run by hand on main counts" 0 "$B" "" \
  "$(run 2026-01-04 "$B" completed success workflow_dispatch)" "$(run 2026-01-03 "$A" completed failure)"
check "a run started again and not finished refuses" 3 "" "started again" \
  "$(run 2026-01-03 "$B" in_progress null push 2)" "$(run 2026-01-02 "$A" completed success)"
check "a run started again and cancelled refuses" 3 "" "started again" \
  "$(run 2026-01-03 "$B" completed cancelled push 2)" "$(run 2026-01-02 "$A" completed success)"
check "a run started again and green gives its commit" 0 "$B" "" "$(run 2026-01-03 "$B" completed success push 2)"
check "the latest run is the one created last, whatever the order of the answer" 3 "" "failure" \
  "$(run 2026-01-02 "$A" completed success)" "$(run 2026-01-03 "$B" completed failure)"
check "no runs is an error" 1 "" "no finished canary"
check "only a first run in progress is an error" 1 "" "no finished canary" "$(run 2026-01-03 "$B" in_progress null)"
check "a run that could not start is an error" 1 "" "startup_failure" "$(run 2026-01-03 "$B" completed startup_failure)"
BREAK=runs check "an error of GitHub is an error" 1 "" "cannot read" "$(run 2026-01-02 "$A" completed success)"
BREAK=json check "an answer that is not JSON is an error" 1 "" "cannot read" "$(run 2026-01-02 "$A" completed success)"
BREAK=deps check "versions that cannot be read are an error" 1 "" "cannot read" "$(run 2026-01-02 "$A" completed success)"
DEPS="$(good_deps | grep -v kafka)" check "an artifact that is missing is an error and is named" 1 "" "gatling-kafka-plugin" \
  "$(run 2026-01-02 "$A" completed success)"
DEPS="$(
  good_deps
  echo '"org.galaxio" %% "gatling-jdbc-plugin" % "1.7.0"'
)" check "an artifact named twice is an error and is named" 1 "" "gatling-jdbc-plugin" "$(run 2026-01-02 "$A" completed success)"
DEPS="$(
  good_deps
  echo '  // was "org.galaxio" %% "gatling-jdbc-plugin" % "1.7.0"'
)" check "a commented line does not count" 0 "$A" "" "$(run 2026-01-02 "$A" completed success)"
DEPS="$(good_deps | sed 's#^\(.*jdbc.*\)#\1 // was "gatling-jdbc-plugin" % "1.7.0"#')" check "an old version in a comment after the code does not count" \
  0 "$A" "" "$(run 2026-01-02 "$A" completed success)"
DEPS="$(good_deps | sed 's/^\(.*kafka\)/  \/\/ \1/')" check "an artifact only in a comment is missing" 1 "" "gatling-kafka-plugin" \
  "$(run 2026-01-02 "$A" completed success)"
BREAK=compose check "an image that cannot be read is an error" 1 "" "cannot read docker-compose.yml" "$(run 2026-01-02 "$A" completed success)"
COMPOSE="  # image: galaxioteam/gatling-sbt-runtime:17-0.11.0" check "an image only in a comment is missing" 1 "" \
  "gatling-sbt-runtime 0 times" "$(run 2026-01-02 "$A" completed success)"
COMPOSE="$(
  good_compose
  good_compose
)" check "an image named twice is an error" 1 "" "gatling-sbt-runtime 2 times" "$(run 2026-01-02 "$A" completed success)"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
