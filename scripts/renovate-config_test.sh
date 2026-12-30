#!/usr/bin/env bash
#
# renovate-config_test.sh — tests for the logic of renovate/config.cjs: which versions of the verified commit it reads.
#
# The options themselves are checked by the validator of Renovate, in the job `renovate` of ci.yml. Needs node; no network.

set -uo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 2

pass=0
fail=0
commit=0123456789012345678901234567890123456789

# check <name> <DEMO_COMMIT> <expected output> <JavaScript that prints, with config and read(artifact, line) at hand>
check() {
  local out
  out="$(DEMO_COMMIT="$2" node -e '
    const config = require("./renovate/config.cjs");
    const read = (artifact, line) => {
      const source = config.customDatasources[`demo-${artifact}`].transformTemplates[0];
      const [, pattern] = source.match(/\$match\(\$l, \/(.*)\/\)/);
      return line.match(new RegExp(pattern))?.[1] ?? "nothing";
    };
    '"$4" 2>&1)"
  if grep -qF -- "$3" <<<"$out"; then
    printf '  ✓ %s\n' "$1"
    pass=$((pass + 1))
  else
    printf '  ✗ %s\n     no %s in: %s\n' "$1" "$3" "$out"
    fail=$((fail + 1))
  fi
}

line='"org.galaxio" %% "gatling-picatinny" % "1.31.0" % Test,'
check "the version of a library is read" "$commit" "1.31.0" "console.log(read('gatling-picatinny', '  $line'))"
check "an old version in a comment after the code is not read" "$commit" "1.31.0" \
  "console.log(read('gatling-picatinny', '$line // was \"gatling-picatinny\" % \"1.30.0\"'))"
check "a line that is a comment gives nothing" "$commit" "nothing" "console.log(read('gatling-picatinny', '  // $line'))"
check "another library gives nothing" "$commit" "nothing" "console.log(read('gatling-jdbc-plugin', '$line'))"
check "a version of two numbers gives nothing" "$commit" "nothing" \
  "console.log(read('gatling-picatinny', '\"org.galaxio\" %% \"gatling-picatinny\" % \"1.31\"'))"
check "the versions come from the verified commit" "$commit" "/demo-repository/$commit/project/Dependencies.scala" \
  "console.log(config.customDatasources['demo-gatling-amqp-plugin'].defaultRegistryUrlTemplate)"
image='    image: galaxioteam/gatling-sbt-runtime:17-0.11.0'
check "the version of the images is read without the Java of the tag" "$commit" "0.11.0" "console.log(read('docker-images', '$image'))"
check "an image in a comment is not read" "$commit" "nothing" "console.log(read('docker-images', '  # ${image# }'))"
check "another image gives nothing" "$commit" "nothing" "console.log(read('docker-images', '    image: galaxioteam/base-jdk:17-0.11.0'))"
check "the images come from the verified commit" "$commit" "/demo-repository/$commit/docker-compose.yml" \
  "console.log(config.customDatasources['demo-docker-images'].defaultRegistryUrlTemplate)"
check "without a commit there are no such sources" "" "undefined" "console.log(config.customDatasources)"
check "a commit that is not one is refused" "main" "DEMO_COMMIT is not a commit" "console.log('taken')"
allowed='(command) => config.allowedCommands.some((pattern) => new RegExp(pattern).test(command))'
check "a repository may carry its pins after an update" "" "true true" \
  "const allowed = $allowed; console.log(allowed('bash scripts/update-pins.sh'), allowed('bash .github/scripts/update-pins.sh'))"
check "and run nothing else that way" "" "false false" \
  "const allowed = $allowed; console.log(allowed('bash scripts/update-pins.sh; id'), allowed('bash other/scripts/update-pins.sh'))"
check "the maintainer is asked to look at every pull request of the bot" "" "jigarkhwar jigarkhwar" \
  "console.log(String(config.assignees), String(config.reviewers))"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
