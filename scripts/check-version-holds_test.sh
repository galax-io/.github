#!/usr/bin/env bash
#
# check-version-holds_test.sh — tests for check-version-holds.sh.
#
# Each case is a renovate.json of its own. Hermetic: no network, no credentials.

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

# check <name> <code> <output part> <renovate.json>
check() {
  local out rc
  printf '%s\n' "$4" >"$tmp/renovate.json"
  out="$(bash "$here/check-version-holds.sh" "$tmp/renovate.json" 2>&1)"
  rc=$?
  if [ "$rc" != "$2" ]; then
    bad "$1" "exit $rc, not $2: $out"
  elif ! grep -qF -- "$3" <<<"$out"; then
    bad "$1" "no '$3' in: $out"
  else
    ok "$1"
  fi
}

# hold <extra fields of the rule>
hold() { printf '{"packageRules": [{"matchPackageNames": ["org.galaxio:gatling-amqp-plugin"], %s}]}' "$1"; }
only='"allowedVersions": "!/^1\\.4\\.0$/"'

check "no holds" 0 "" '{"packageRules": [{"matchPackageNames": ["org.galaxio:**"], "semanticCommitType": "fix"}]}'
check "no package rules at all" 0 "" '{}'
check "a hold with a task and a reason" 0 "" "$(hold "$only, \"description\": \"BCKLG-1: breaks HTTPS\"")"
check "the same as a list of lines" 0 "" "$(hold "$only, \"description\": [\"BCKLG-1: breaks HTTPS\", \"see the release notes\"]")"
check "two broken versions in one hold" 0 "" "$(hold '"allowedVersions": "!/^(1\\.4\\.0|1\\.4\\.1)$/", "description": "BCKLG-1: both break HTTPS"')"
check "no description" 1 "org.galaxio:gatling-amqp-plugin" "$(hold "$only")"
check "no task" 1 "BCKLG-<N>" "$(hold "$only, \"description\": \"breaks HTTPS\"")"
check "a task and no reason" 1 "BCKLG-<N>" "$(hold "$only, \"description\": \"BCKLG-1:  \"")"
check "an internal version switched off" 1 "enabled" "$(hold '"enabled": false, "description": "BCKLG-1: later"')"
check "major versions switched off" 1 "enabled" "$(hold '"enabled": false, "matchUpdateTypes": ["major"], "description": "BCKLG-1: later"')"
check "a rule without names switches everything off" 1 "enabled" '{"packageRules": [{"matchUpdateTypes": ["major"], "enabled": false}]}'
check "a pattern for every package switches everything off" 1 "enabled" '{"packageRules": [{"matchPackageNames": ["*"], "enabled": false}]}'
check "an image switched off by its dependency name" 1 "galaxioteam/gatling-sbt-runtime" \
  '{"packageRules": [{"matchDepNames": ["galaxioteam/gatling-sbt-runtime"], "enabled": false}]}'
check "a repository of the organization switched off" 1 "galax-io/parsec" \
  '{"packageRules": [{"matchPackageNames": ["galax-io/parsec"], "enabled": false}]}'
check "updates of the repository switched off" 1 "enabled" '{"enabled": false}'
check "an internal version in ignoreDeps" 1 "ignoreDeps" '{"ignoreDeps": ["org.galaxio:gatling-picatinny"]}'
check "allowedVersions that is a range" 1 "allowedVersions" "$(hold '"allowedVersions": "<1.4.0", "description": "BCKLG-1: breaks HTTPS"')"
check "allowedVersions that refuses a whole line" 1 "allowedVersions" "$(hold '"allowedVersions": "!/^1\\./", "description": "BCKLG-1: breaks HTTPS"')"
check "a third-party library switched off" 0 "" '{"packageRules": [{"matchPackageNames": ["org.postgresql:postgresql"], "enabled": false}]}'
check "a third-party library in ignoreDeps" 0 "" '{"ignoreDeps": ["org.postgresql:postgresql"]}'
check "every wrong hold is named" 1 "gatling-jdbc-plugin" \
  '{"packageRules": [{"matchPackageNames": ["org.galaxio:gatling-amqp-plugin"], "enabled": false}, {"matchPackageNames": ["org.galaxio:gatling-jdbc-plugin"], "enabled": false}]}'
check "a file that is not JSON" 2 "cannot read" '{'
out="$(bash "$here/check-version-holds.sh" "$tmp/none.json" 2>&1)"
rc=$?
if [ "$rc" = 2 ]; then ok "no file"; else bad "no file" "exit $rc: $out"; fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
