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
check "a regular expression for every package" 1 "enabled" '{"packageRules": [{"matchPackageNames": ["/.*/"], "enabled": false}]}'
check "a regular expression for the plugins" 1 "enabled" '{"packageRules": [{"matchPackageNames": ["/gatling-.*-plugin/"], "enabled": false}]}'
check "a glob that hides the name of Galaxio" 1 "enabled" '{"packageRules": [{"matchPackageNames": ["org.g*:**"], "enabled": false}]}'
check "a regular expression that is broken" 1 "enabled" '{"packageRules": [{"matchPackageNames": ["/(/"], "enabled": false}]}'
check "everything but a third-party library switched off" 1 "enabled" \
  '{"packageRules": [{"matchPackageNames": ["!org.postgresql:postgresql"], "enabled": false}]}'
check "everything but Galaxio switched off" 0 "" \
  '{"packageRules": [{"matchPackageNames": ["!org.galaxio:**", "!galaxioteam/**", "!/galax-io/"], "enabled": false}]}'
check "a third-party regular expression switched off" 0 "" '{"packageRules": [{"matchPackageNames": ["/^io\\.gatling/"], "enabled": false}]}'
check "allowedVersions for the whole repository" 1 "allowedVersions" '{"allowedVersions": "<1.4.0"}'
check "major versions of the repository switched off" 1 "major" '{"major": {"enabled": false}}'
check "major versions of a library switched off inside its rule" 1 "major" "$(hold '"major": {"enabled": false}')"
check "a range for the minor versions of a library" 1 "minor" "$(hold '"minor": {"allowedVersions": "<2"}')"
check "a setting of the major versions that holds nothing" 0 "" "$(hold '"major": {"semanticCommitType": "feat"}')"
check "allowedVersions without a value holds nothing" 0 "" "$(hold '"allowedVersions": null')"
check "a description that is not text" 1 "BCKLG-<N>" "$(hold "$only, \"description\": [123]")"
check "a broken tag of an image" 0 "" \
  '{"packageRules": [{"matchPackageNames": ["galaxioteam/gatling-sbt-runtime"], "allowedVersions": "!/^17-0\\.12\\.0$/", "description": "BCKLG-1: does not start"}]}'
check "a broken tag of the CLI" 0 "" \
  '{"packageRules": [{"matchPackageNames": ["https://github.com/galax-io/galaxio-cli"], "allowedVersions": "!/^v0\\.23\\.0$/", "description": "BCKLG-1: does not start"}]}'
check "every tag of a Java refused" 1 "allowedVersions" \
  '{"packageRules": [{"matchPackageNames": ["galaxioteam/gatling-sbt-runtime"], "allowedVersions": "!/^17-/", "description": "BCKLG-1: does not start"}]}'
check "an exclusion that is a broken expression excludes nothing" 1 "enabled" \
  '{"packageRules": [{"matchPackageNames": ["org.galaxio:gatling-picatinny", "!/(/"], "enabled": false}]}'
check "an exclusion that matches nothing excludes nothing" 1 "enabled" \
  '{"packageRules": [{"matchPackageNames": ["org.galaxio:gatling-picatinny", "!{1}"], "enabled": false}]}'
check "an expression keeps its case, as in Renovate" 1 "enabled" \
  '{"packageRules": [{"matchPackageNames": ["*", "!/GALAXIO/", "!/GALAX-IO/"], "enabled": false}]}'
check "a glob with a set of letters" 1 "enabled" \
  '{"packageRules": [{"matchPackageNames": ["org.g[a]laxio:**"], "enabled": false}]}'
check "a glob with alternatives" 1 "enabled" \
  '{"packageRules": [{"matchPackageNames": ["org.g{a,b}laxio:**"], "enabled": false}]}'
check "a glob excludes whatever its case, as in Renovate" 0 "" \
  '{"packageRules": [{"matchPackageNames": ["!ORG.GALAXIO:**", "!GALAXIOTEAM/**", "!/galax-io/"], "enabled": false}]}'
check "third-party alternatives switched off" 0 "" \
  '{"packageRules": [{"matchPackageNames": ["io.{gatling,netty}:**"], "enabled": false}]}'
check "the modules of Galaxio switched off by a glob" 1 "enabled" \
  '{"packageRules": [{"matchPackageNames": ["github.com/gala*/**"], "enabled": false}]}'
check "a manager switched off" 1 "sbt" '{"sbt": {"enabled": false}}'
check "a manager set up and left on" 0 "" '{"sbt": {"managerFilePatterns": ["/x/"]}}'
check "no manager enabled" 1 "enabledManagers" '{"enabledManagers": []}'
check "files left out" 1 "ignorePaths" '{"ignorePaths": ["**"]}'
check "the lesson about the upgrade from an old release left out" 0 "" '{"ignorePaths": ["examples/tutorials/upgrade/**"]}'
check "another directory left out beside the lesson" 1 "ignorePaths" '{"ignorePaths": ["examples/tutorials/upgrade/**", "examples/scala-sbt/**"]}'
check "every lesson left out" 1 "ignorePaths" '{"ignorePaths": ["examples/tutorials/**"]}'
check "a path that is not in a list" 1 "ignorePaths" '{"ignorePaths": "examples/**"}'
check "only the lesson looked at" 1 "includePaths" '{"includePaths": ["examples/tutorials/upgrade/**"]}'
check "only some files looked at" 1 "includePaths" '{"includePaths": ["docs/**"]}'
check "a preset" 1 "extends" '{"extends": [":disableMajorUpdates"]}'
check "a preset inside the rule of a library" 1 "extends" "$(hold '"extends": ["monorepo:x"]')"
check "an approval that is never given, for the repository" 1 "dependencyDashboardApproval" '{"dependencyDashboardApproval": true}'
check "an approval that is never given, for a library" 1 "dependencyDashboardApproval" "$(hold '"dependencyDashboardApproval": true')"
check "an approval that is never given, for major versions" 1 "dependencyDashboardApproval" '{"major": {"dependencyDashboardApproval": true}}'
check "every wrong hold is named" 1 "gatling-jdbc-plugin" \
  '{"packageRules": [{"matchPackageNames": ["org.galaxio:gatling-amqp-plugin"], "enabled": false}, {"matchPackageNames": ["org.galaxio:gatling-jdbc-plugin"], "enabled": false}]}'
check "a file that is not JSON" 2 "cannot read" '{'
out="$(bash "$here/check-version-holds.sh" "$tmp/none.json" 2>&1)"
rc=$?
if [ "$rc" = 2 ]; then ok "no file"; else bad "no file" "exit $rc: $out"; fi

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
