#!/usr/bin/env bash
# reusable_workflows_test.sh — contracts of the reusable workflows under .github/workflows/reusable-*.yml.
#
# Hermetic: reads the workflow YAML files and runs the gitleaks and govulncheck step scripts with stubs.
# Checks: workflow_call trigger, runner input default, SHA-pinned actions, digest-pinned container images,
# persist-credentials: false, read-only permissions, no pull_request_target, no secrets references,
# no ${{ }} inside run: blocks, offline container confinement (--network none + :ro), and gitleaks flags.
# shellcheck disable=SC2016 # patterns match literal workflow text such as `${{ }}` and `$VAR`
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WF_DIR="$ROOT/.github/workflows"

REUSABLES=(
  reusable-workflow-lint.yml
  reusable-secrets.yml
  reusable-rules.yml
  reusable-speckit.yml
  reusable-go-security.yml
  reusable-trivy.yml
)

pass=0
fail=0
check() {
  local description=$1
  shift
  if "$@"; then
    printf '  PASS %s\n' "$description"
    pass=$((pass + 1))
  else
    printf '  FAIL %s\n' "$description" >&2
    fail=$((fail + 1))
  fi
}

contains() { [ -f "$1" ] && grep -Eq -- "$2" "$1"; }
lacks() { [ -f "$1" ] && ! grep -Eq -- "$2" "$1"; }
no_run_expressions() {
  awk '
    /^[[:space:]]*(-[[:space:]]+)?run:[[:space:]]*[|>][-+]?[[:space:]]*$/ {
      match($0, /^[[:space:]]*/)
      ind = RLENGTH
      on = 1
      next
    }
    /^[[:space:]]*(-[[:space:]]+)?run:/ {
      if ($0 ~ /\$\{\{/) bad = 1
      next
    }
    on {
      if ($0 ~ /^[[:space:]]*$/) next
      match($0, /^[[:space:]]*/)
      if (RLENGTH <= ind) { on = 0 }
      else if ($0 ~ /\$\{\{/) { bad = 1 }
    }
    END { exit bad }
  ' "$1"
}

echo "reusable workflows"

for name in "${REUSABLES[@]}"; do
  wf="$WF_DIR/$name"
  check "$name exists" test -f "$wf"
  [ -f "$wf" ] || continue
  check "$name triggers on workflow_call" contains "$wf" '^  workflow_call:'
  check "$name accepts runner input defaulting to ubuntu-latest" \
    bash -c 'awk "/^      runner:/ {on=1; next} on && /^      [a-z]/ {exit} on" "$1" | grep -q "default: .ubuntu-latest."' _ "$wf"
  check "$name asks for contents: read" contains "$wf" '^  contents: read$'
  check "$name asks for no write permission" lacks "$wf" '^ +[a-z-]+: write$'
  check "$name never uses pull_request_target" lacks "$wf" 'pull_request_target'
  check "$name references no secrets" lacks "$wf" '\$\{\{ *secrets\.'
  check "$name pins every external action to a 40-char SHA" \
    bash -c '! grep -E "^ +(- )?uses: " "$1" | grep -vE "uses: (\./|[^@]+@[0-9a-f]{40}( |$))" | grep -q .' _ "$wf"
  check "$name sets persist-credentials: false on every checkout" \
    bash -c '[ "$(grep -c "uses: actions/checkout@" "$1")" -eq "$(grep -c "persist-credentials: false" "$1")" ]' _ "$wf"
  check "$name keeps expressions out of run scripts" no_run_expressions "$wf"
  check "$name references only public galax-io/.github repository" \
    bash -c '! grep -oE "galax-io/[A-Za-z0-9_.-]+" "$1" | grep -qv "^galax-io/\\.github$"' _ "$wf"
done

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

lint_wf="$WF_DIR/reusable-workflow-lint.yml"
if [ -f "$lint_wf" ]; then
  check "workflow-lint pins actionlint image by digest" \
    contains "$lint_wf" 'ACTIONLINT_IMAGE: rhysd/actionlint@sha256:[0-9a-f]{64} # [0-9]+\.[0-9]+\.[0-9]+'
  check "workflow-lint pins zizmor image by digest" \
    contains "$lint_wf" 'ZIZMOR_IMAGE: ghcr\.io/zizmorcore/zizmor@sha256:[0-9a-f]{64} # [0-9]+\.[0-9]+\.[0-9]+'
  check "workflow-lint pins shellcheck image by digest" \
    contains "$lint_wf" 'SHELLCHECK_IMAGE: koalaman/shellcheck@sha256:[0-9a-f]{64} # [0-9]+\.[0-9]+\.[0-9]+'
  check "workflow-lint confines actionlint to --network none and :ro" \
    contains "$lint_wf" 'docker run --rm --network none -v "\$PWD:/repo:ro".*\$ACTIONLINT_IMAGE'
  check "workflow-lint ignores actionlint cache-mode false positive" \
    bash -c 'grep -qF -- "-ignore '\''unexpected key \"cache-mode\" for \"(workflow|job)\" section'\''" "$1"' _ "$lint_wf"
  check "workflow-lint mounts repo :ro for zizmor" \
    contains "$lint_wf" 'docker run --rm -e GH_TOKEN -v "\$PWD:/repo:ro".*\$ZIZMOR_IMAGE'
  check "workflow-lint confines shellcheck to --network none and :ro" \
    contains "$lint_wf" 'docker run --rm --network none -v "\$PWD:/mnt:ro".*\$SHELLCHECK_IMAGE'
  check "workflow-lint checks composite actions only when asked" \
    bash -c 'awk "/^      lint-actions:/ {on=1; next} on && /^      [a-z]/ {exit} on" "$1" | grep -q "default: false"' _ "$lint_wf"
  awk '/- name: workflow files/ { on = 1; next } on && /^      - name:/ { exit } on && /run: \|/ { run = 1; next } on && run { sub(/^          /, ""); print }' "$lint_wf" >"$tmp/lint.sh"
  check "workflow-lint step script extracted" test -s "$tmp/lint.sh"
  mkdir -p "$tmp/repo/.github/workflows" "$tmp/repo/.github/actions/one" "$tmp/lint-bin"
  touch "$tmp/repo/.github/workflows/ci.yml" "$tmp/repo/.github/actions/one/action.yml"
  printf '#!/bin/sh\nprintf "%%s\\n" "$*" >>"%s/lint.log"\n' "$tmp" >"$tmp/lint-bin/docker"
  chmod +x "$tmp/lint-bin/docker"
  lint() {
    : >"$tmp/lint.log"
    (cd "$tmp/repo" && env PATH="$tmp/lint-bin:$PATH" ACTIONLINT_IMAGE=actionlint ZIZMOR_IMAGE=zizmor LINT_ACTIONS="$1" bash "$tmp/lint.sh")
  }
  lint true
  check "workflow-lint gives the actions to zizmor" grep -qE '^run .* zizmor .*\.github/actions/one/action\.yml' "$tmp/lint.log"
  check "workflow-lint keeps the actions from actionlint" \
    bash -c '! grep -E "^run .* actionlint " "$1" | grep -q "actions/one"' _ "$tmp/lint.log"
  lint false
  check "workflow-lint leaves the actions alone by default" bash -c '! grep -q "actions/one" "$1"' _ "$tmp/lint.log"
  check "workflow-lint of this repository checks its actions" contains "$WF_DIR/workflow-lint.yml" '^      lint-actions: true$'
  check "workflow-lint of this repository starts on a change of an action" \
    bash -c '[ "$(grep -c "\.github/actions/\*\*" "$1")" -eq 2 ]' _ "$WF_DIR/workflow-lint.yml"
  check "workflow-lint scans both *.yml and *.yaml" \
    contains "$lint_wf" "-name '\*\.yml' -o -name '\*\.yaml'"
  check "workflow-lint excludes nested .specify, .claude/skills, and .agents" \
    contains "$lint_wf" ":!\*/\.specify/\*.*:!\*/\.claude/skills/\*.*:!\*/\.agents/\*"
fi

secrets_wf="$WF_DIR/reusable-secrets.yml"
if [ -f "$secrets_wf" ]; then
  check "secrets pins gitleaks image by digest" \
    contains "$secrets_wf" 'GITLEAKS_IMAGE: ghcr\.io/gitleaks/gitleaks@sha256:[0-9a-f]{64} # [0-9]+\.[0-9]+\.[0-9]+'
  check "secrets confines gitleaks to --network none and :ro" \
    contains "$secrets_wf" 'docker run --rm --network none -v "\$PWD:/repo:ro" -w /repo'
  check "secrets fetches full history" contains "$secrets_wf" '^          fetch-depth: 0$'

  awk '/- name: gitleaks/ { on = 1; next } on && /^      - name:/ { exit } on && /run: \|/ { run = 1; next } on && run { sub(/^          /, ""); print }' "$secrets_wf" >"$tmp/scan.sh"
  check "secrets gitleaks step script extracted" test -s "$tmp/scan.sh"

  IMAGE='ghcr.io/gitleaks/gitleaks@sha256:0000000000000000000000000000000000000000000000000000000000000000'
  scan() {
    local event=$1 exit_code=$2 base=${3-1111111} head=${4-2222222}
    local bin="$tmp/bin"
    rm -rf "$bin" "$tmp/docker.log" "$tmp/out"
    mkdir -p "$bin"
    printf '#!/bin/sh\nprintf "%%s\\n" "$*" >>"%s/docker.log"\nexit %s\n' "$tmp" "$exit_code" >"$bin/docker"
    chmod +x "$bin/docker"
    (cd "$tmp" && env PATH="$bin:$PATH" GITLEAKS_IMAGE="$IMAGE" EVENT_NAME="$event" BASE_SHA="$base" HEAD_SHA="$head" \
      bash "$tmp/scan.sh" >"$tmp/out" 2>&1)
  }

  scan pull_request 0 && rc=0 || rc=$?
  check "secrets pull_request clean exits 0" test "$rc" -eq 0
  check "secrets pull_request scans base..head" grep -qE -- '--log-opts=1111111\.\.2222222' "$tmp/docker.log"
  check "secrets passes --verbose --redact --exit-code 2" grep -qE -- '--verbose --redact.*--exit-code 2' "$tmp/docker.log"

  scan pull_request 0 "" 2222222 && rc=0 || rc=$?
  check "secrets pull_request rejects empty BASE_SHA" test "$rc" -ne 0
  check "secrets pull_request empty BASE_SHA reports error" grep -qE -- 'non-empty base and head SHAs' "$tmp/out"

  scan pull_request 0 1111111 "" && rc=0 || rc=$?
  check "secrets pull_request rejects empty HEAD_SHA" test "$rc" -ne 0
  check "secrets pull_request empty HEAD_SHA reports error" grep -qE -- 'non-empty base and head SHAs' "$tmp/out"

  scan workflow_dispatch 0 && rc=0 || rc=$?
  check "secrets workflow_dispatch clean exits 0" test "$rc" -eq 0
  check "secrets workflow_dispatch scans --all" grep -qE -- '--log-opts=--all' "$tmp/docker.log"

  scan pull_request 2 && rc=0 || rc=$?
  check "secrets leak exits non-zero" test "$rc" -ne 0
  check "secrets leak reports secret message" grep -qE -- 'secret' "$tmp/out"

  scan pull_request 1 && rc=0 || rc=$?
  check "secrets tool error exits non-zero" test "$rc" -ne 0
  check "secrets tool error names status 1" grep -qE -- 'gitleaks failed with 1' "$tmp/out"
fi

gosec_wf="$WF_DIR/reusable-go-security.yml"
if [ -f "$gosec_wf" ]; then
  check "go-security cache key includes Go version" \
    contains "$gosec_wf" 'key: tools-\$\{\{ runner\.os \}\}-\$\{\{ runner\.arch \}\}-go-\$\{\{ steps\.go\.outputs\.go-version \}\}-govulncheck-'

  awk '/- name: Run govulncheck/ { on = 1; next } on && /^      - name:/ { exit } on && /run: \|/ { run = 1; next } on && run { sub(/^          /, ""); print }' "$gosec_wf" >"$tmp/govuln.sh"
  check "go-security govulncheck step script extracted" test -s "$tmp/govuln.sh"

  run_govuln() {
    local exit_code=$1 output=$2 allowlist=${3-}
    local bin="$tmp/gbin" work="$tmp/gwork"
    rm -rf "$bin" "$work" "$tmp/gout"
    mkdir -p "$bin" "$work"
    printf '%s\n' "$output" >"$tmp/stub-scan.txt"
    printf '#!/bin/sh\ncat "%s/stub-scan.txt"\nexit %s\n' "$tmp" "$exit_code" >"$bin/govulncheck"
    chmod +x "$bin/govulncheck"
    local allow_path="$work/allow.txt"
    if [ -n "$allowlist" ]; then
      printf '%s\n' "$allowlist" >"$allow_path"
    fi
    (cd "$work" && env PATH="$bin:$PATH" ALLOWLIST_PATH="$allow_path" \
      bash "$tmp/govuln.sh" >"$tmp/gout" 2>&1)
  }

  vuln_out='Vulnerability #1: GO-2026-0001
  More info: https://pkg.go.dev/vuln/GO-2026-0001'

  run_govuln 0 'No vulnerabilities found.' && rc=0 || rc=$?
  check "govulncheck exit 0 passes" test "$rc" -eq 0

  run_govuln 3 "$vuln_out" && rc=0 || rc=$?
  check "govulncheck exit 3 without allowlist fails" test "$rc" -ne 0
  check "govulncheck exit 3 without allowlist reports missing file" grep -qE -- 'no allowlist exists' "$tmp/gout"

  run_govuln 3 "$vuln_out" 'GO-2026-0001 # accepted' && rc=0 || rc=$?
  check "govulncheck exit 3 with allowed vuln passes" test "$rc" -eq 0

  run_govuln 3 "$vuln_out" 'GO-2026-9999 # other' && rc=0 || rc=$?
  check "govulncheck exit 3 with unallowed vuln fails" test "$rc" -ne 0
  check "govulncheck exit 3 with unallowed vuln names GO-2026-0001" grep -qE -- 'not allowed: GO-2026-0001' "$tmp/gout"

  run_govuln 3 "$vuln_out" '# comment only' && rc=0 || rc=$?
  check "govulncheck exit 3 with comments-only allowlist fails" test "$rc" -ne 0
  check "govulncheck exit 3 with comments-only allowlist names GO-2026-0001" grep -qE -- 'not allowed: GO-2026-0001' "$tmp/gout"

  run_govuln 3 'unexpected output format' 'GO-2026-0001' && rc=0 || rc=$?
  check "govulncheck exit 3 with unparseable output fails" test "$rc" -ne 0
  check "govulncheck exit 3 with unparseable output names parse failure" grep -qE -- 'no vulnerability parsed' "$tmp/gout"

  run_govuln 2 'tool crashed' && rc=0 || rc=$?
  check "govulncheck exit 2 exits with status 2" test "$rc" -eq 2
fi

trivy_wf="$WF_DIR/reusable-trivy.yml"
if [ -f "$trivy_wf" ]; then
  check "trivy pins image by digest" \
    contains "$trivy_wf" 'TRIVY_IMAGE: ghcr\.io/aquasecurity/trivy@sha256:[0-9a-f]{64} # [0-9]+\.[0-9]+\.[0-9]+'
  check "trivy confines fs/config/sbom to --network none and :ro" \
    contains "$trivy_wf" 'docker run --rm --network none -v "\$HOME/\.cache/trivy:/cache" -v "\$PWD:/repo:ro"'

  awk '/- name: Run Trivy/ { on = 1; next } on && /^      - name:/ { exit } on && /run: \|/ { run = 1; next } on && run { sub(/^          /, ""); print }' "$trivy_wf" >"$tmp/trivy.sh"
  check "trivy step script extracted" test -s "$tmp/trivy.sh"

  TRIVY_IMG='ghcr.io/aquasecurity/trivy@sha256:0000000000000000000000000000000000000000000000000000000000000000'
  run_trivy() {
    local scan_type=$1 target=$2 exit_code=$3 docker_rc=$4 ignore_file=${5-}
    local bin="$tmp/tbin" work="$tmp/twork"
    rm -rf "$bin" "$work" "$tmp/tdocker.log" "$tmp/tout"
    mkdir -p "$bin" "$work"
    printf '#!/bin/sh\nprintf "%%s\\n" "$*" >>"%s/tdocker.log"\nexit %s\n' "$tmp" "$docker_rc" >"$bin/docker"
    chmod +x "$bin/docker"
    if [ -n "$ignore_file" ]; then
      touch "$work/$ignore_file"
    fi
    (cd "$work" && env PATH="$bin:$PATH" HOME="$tmp/thome" TRIVY_IMAGE="$TRIVY_IMG" \
      SCAN_TYPE="$scan_type" TARGET="$target" SCANNERS="vuln" SEVERITY="HIGH,CRITICAL" \
      IGNORE_UNFIXED="true" SKIP_DIRS=".specify,.claude,.agents" EXIT_CODE="$exit_code" \
      bash "$tmp/trivy.sh" >"$tmp/tout" 2>&1)
  }

  run_trivy fs . 1 0 && rc=0 || rc=$?
  check "trivy fs clean exits 0" test "$rc" -eq 0
  check "trivy fs runs with --network none and :ro" grep -qE -- '--network none .*-v .*:/repo:ro' "$tmp/tdocker.log"
  check "trivy fs passes --skip-db-update --scanners vuln --ignore-unfixed" grep -qE -- '--skip-db-update --scanners vuln --ignore-unfixed' "$tmp/tdocker.log"
  check "trivy fs skips .specify,.claude,.agents" grep -qE -- '--skip-dirs \.specify --skip-dirs \.claude --skip-dirs \.agents' "$tmp/tdocker.log"

  run_trivy fs . 1 0 .trivyignore.yaml && rc=0 || rc=$?
  check "trivy auto-detects .trivyignore.yaml" grep -qE -- '--ignorefile /repo/\.trivyignore\.yaml' "$tmp/tdocker.log"

  run_trivy config . 1 0 && rc=0 || rc=$?
  check "trivy config omits --skip-db-update and --ignore-unfixed" bash -c '! grep -qE -- "--skip-db-update|--ignore-unfixed" "$1"' _ "$tmp/tdocker.log"

  run_trivy bogus . 1 0 && rc=0 || rc=$?
  check "trivy rejects invalid scan-type" test "$rc" -ne 0
  check "trivy invalid scan-type reports error" grep -qE -- 'unsupported scan-type: bogus' "$tmp/tout"

  run_trivy fs . 1 1 && rc=0 || rc=$?
  check "trivy propagates non-zero exit code" test "$rc" -eq 1
fi

check "dogfood workflow-lint.yml exists" test -f "$WF_DIR/workflow-lint.yml"
check "dogfood workflow-lint.yml triggers on .github/zizmor.yml" contains "$WF_DIR/workflow-lint.yml" "'.github/zizmor.yml'"
check "dogfood format.yml exists" test -f "$WF_DIR/format.yml"
check "dogfood trivy.yml exists" test -f "$WF_DIR/trivy.yml"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
