#!/usr/bin/env bash
# secrets_workflow_test.sh — contract of the local secrets caller in galax-io/.github.
# The implementation lives in .github/workflows/reusable-secrets.yml (tested by reusable_workflows_test.sh).
# shellcheck disable=SC2016 # patterns match literal workflow text such as `${{ }}`
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORKFLOW="$ROOT/.github/workflows/secrets.yml"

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

check 'the secrets workflow exists' test -f "$WORKFLOW"
check 'every pull request starts it, with no path filter' contains "$WORKFLOW" '^  pull_request:'
check 'it has no path filter: a secret in a document is as leaked' lacks "$WORKFLOW" '^ +paths(-ignore)?:'
check 'it can be started by hand, for the whole history' contains "$WORKFLOW" '^  workflow_dispatch:'
check 'it never runs the code of a fork with the rights of the base' lacks "$WORKFLOW" 'pull_request_target'
check 'it reads the repository and writes nothing' contains "$WORKFLOW" '^  contents: read$'
check 'it asks for no other permission' bash -c '[ "$(grep -cE "^  [a-z-]+: (read|write)$" "$1")" -eq 1 ]' _ "$WORKFLOW"
check 'no secret of the organisation is given to it' lacks "$WORKFLOW" '\$\{\{ *secrets\.'
check 'it calls local reusable-secrets.yml' \
  contains "$WORKFLOW" 'uses: \./\.github/workflows/reusable-secrets\.yml$'

printf '%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
