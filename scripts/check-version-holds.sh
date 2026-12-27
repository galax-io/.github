#!/usr/bin/env bash
#
# check-version-holds.sh <renovate.json> — an internal version may be held back only for a named reason.
#
# A hold is a rule of Renovate that keeps a Galaxio version out of a repository. It refuses only the broken versions, by
# their exact numbers, so the next one is offered by itself: "allowedVersions": "!/^1\\.4\\.0$/". Its description starts
# with "BCKLG-<N>: reason", the task that ends it. Switching an internal version off, or a range, is refused (BCKLG-1657).
#
# Exit 0: every hold is in order. Exit 1: the wrong ones, a line each. Exit 2: the file cannot be read.

set -euo pipefail

file="${1:?usage: check-version-holds.sh <renovate.json>}"

problems="$(jq -r '
  def internal: test("^\\*") or test("galaxio|galax-io");
  def names: (.matchPackageNames // []) + (.matchDepNames // []);
  def hits: names as $n | if ($n | length) == 0 then ["every package"] else [$n[] | select(startswith("!") | not) | select(internal)] end;
  def exact: "[0-9]+(\\\\\\.[0-9]+)+";
  def broken_only: test("^!/\\^(" + exact + "|\\(" + exact + "(\\|" + exact + ")+\\))\\$/$");
  def explained: (.description // "") | (if type == "array" then .[0] // "" else . end) | test("^BCKLG-[0-9]+: *[^ ]");
  (if .enabled == false then "the repository: \"enabled\": false switches every update off" else empty end),
  ((.ignoreDeps // [])[] | select(internal) | "\(.): in ignoreDeps, which never ends"),
  ((.packageRules // [])[]
    | hits as $h | select($h | length > 0) | ($h | join(", ")) as $who
    | if .enabled == false then "\($who): \"enabled\": false never ends"
      elif has("allowedVersions") | not then empty
      elif .allowedVersions | broken_only | not then "\($who): allowedVersions may only refuse exact versions, as !/^1\\.4\\.0$/"
      elif explained | not then "\($who): the description must start with BCKLG-<N>: and a reason"
      else empty end)
' "$file" 2>/dev/null)" || {
  echo "check-version-holds: cannot read $file" >&2
  exit 2
}
[ -z "$problems" ] && exit 0
printf 'check-version-holds: %s\n' "$problems" >&2
exit 1
