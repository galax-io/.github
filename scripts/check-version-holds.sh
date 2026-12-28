#!/usr/bin/env bash
#
# check-version-holds.sh <renovate.json> — an internal version may be held back only for a named reason.
#
# A hold is a rule of Renovate that keeps a Galaxio version out of a repository. It refuses only the broken versions, by
# their exact numbers, so the next one is offered by itself: "allowedVersions": "!/^1\\.4\\.0$/". Its description starts
# with "BCKLG-<N>: reason", the task that ends it. Switching an internal version off, or a range, is refused (BCKLG-1657).
#
# One path may be left out of the updates: examples/tutorials/upgrade, the lesson that starts from an old release.
#
# Exit 0: every hold is in order. Exit 1: the wrong ones, a line each. Exit 2: the file cannot be read.

set -euo pipefail

file="${1:?usage: check-version-holds.sh <renovate.json>}"

problems="$(jq -r '
  def named: test("galaxio|galax-io");
  def libraries: ["gatling-picatinny", "gatling-kafka-plugin", "gatling-jdbc-plugin", "gatling-amqp-plugin", "sbt-schema-registry-plugin"];
  def samples:
    (libraries | map("org.galaxio:" + .) + map("org.galaxio:" + . + "_2.13"))
    + ["galaxioteam/gatling-sbt-runtime", "galaxioteam/gatling-maven-runtime", "galaxioteam/gatling-gradle-runtime",
      "galax-io/galaxio-cli", "https://github.com/galax-io/galaxio-cli",
      "github.com/galax-io/parsec"];
  def glob:
    gsub("(?<c>[.+^$()|\\\\])"; "\\" + .c) | gsub("\\*+"; ".*") | gsub("\\?"; ".")
    | gsub("\\{"; "(") | gsub("\\}"; ")") | gsub(","; "|") | "^" + . + "$";
  def matches($pattern; $broken):
    . as $name
    | if $pattern == $name then true
      elif $pattern | test("^/.*/i?$") then
        (if $pattern | endswith("i") then "i" else "" end) as $flags
        | (try ($name | test($pattern | sub("^/"; "") | sub("/i?$"; ""); $flags)) catch $broken)
      else (try ($name | test($pattern | glob; "i")) catch $broken) end;
  def hits($known):
    . as $all
    | [$all[] | select(startswith("!") | not)] as $wanted
    | [$all[] | select(startswith("!")) | .[1:]] as $unwanted
    | [$known[], ($wanted[] | select(named))]
    | map(. as $name | select(all($unwanted[]; . as $p | $name | matches($p; false) | not)))
    | . as $names
    | if ($wanted | length) == 0 then (if ($names | length) > 0 then ["every package"] else [] end)
      else [$wanted[] | . as $p | select(any($names[]; matches($p; true)))] end;
  def who:
    ((.matchPackageNames // []) | hits(samples)) as $packages
    | ((.matchDepNames // []) | hits(samples + libraries)) as $deps
    | if ($packages | length) == 0 or ($deps | length) == 0 then []
      else ($packages + $deps | map(select(. != "every package"))) | if length == 0 then ["every package"] else . end end;
  def exact: "(v|[0-9]+-)?[0-9]+(\\\\\\.[0-9]+)+";
  def broken_only: tostring | test("^!/\\^(" + exact + "|\\(" + exact + "(\\|" + exact + ")+\\))\\$/$");
  def explained: (.description // "") | (if type == "array" then .[0] // "" else . end) | tostring | test("^BCKLG-[0-9]+: *[^ ]");
  def by_type($who):
    ("major", "minor", "patch") as $type
    | .[$type] // {}
    | if .enabled == false then "\($who): \"\($type)\": {\"enabled\": false} never ends"
      elif .dependencyDashboardApproval == true then "\($who): \"\($type)\": dependencyDashboardApproval waits for a dashboard that is off"
      elif .allowedVersions != null then "\($who): \"\($type)\" may not hold versions back with allowedVersions"
      else empty end;
  (if .enabled == false then "the repository: \"enabled\": false switches every update off" else empty end),
  (if .allowedVersions != null then "the repository: allowedVersions belongs in the rule of one library" else empty end),
  by_type("the repository"),
  (if .dependencyDashboardApproval == true then "the repository: dependencyDashboardApproval waits for a dashboard that is off" else empty end),
  (if .enabledManagers == [] then "the repository: enabledManagers is empty, so nothing is updated" else empty end),
  (if .includePaths != null then "the repository: includePaths hides versions without a task" else empty end),
  (.ignorePaths // [] | if type == "array" then .[] else . end | select(. != "examples/tutorials/upgrade/**")
    | "the repository: ignorePaths hides versions without a task: \(.)"),
  (if .extends != null then "the repository: extends brings rules that are not checked here" else empty end),
  (("sbt", "maven", "gradle", "docker-compose", "dockerfile", "github-actions", "custom.regex") as $manager
    | select(.[$manager].enabled == false) | "the repository: \"\($manager)\": {\"enabled\": false} never ends"),
  ((.ignoreDeps // [])[] | . as $dep | select(named or any(libraries[]; . == $dep)) | "\($dep): in ignoreDeps, which never ends"),
  ((.packageRules // [])[]
    | who as $h | select($h | length > 0) | ($h | join(", ")) as $who
    | by_type($who),
      (if .dependencyDashboardApproval == true then "\($who): dependencyDashboardApproval waits for a dashboard that is off" else empty end),
      (if .extends != null then "\($who): extends brings rules that are not checked here" else empty end),
      (if .enabled == false then "\($who): \"enabled\": false never ends"
      elif .allowedVersions == null then empty
      elif .allowedVersions | broken_only | not then "\($who): allowedVersions may only refuse exact versions, as !/^1\\.4\\.0$/"
      elif explained | not then "\($who): the description must start with BCKLG-<N>: and a reason"
      else empty end))
' "$file" 2>/dev/null)" || {
  echo "check-version-holds: cannot read $file" >&2
  exit 2
}
[ -z "$problems" ] && exit 0
printf 'check-version-holds: %s\n' "$problems" >&2
exit 1
