#!/usr/bin/env bash
#
# verified-demo.sh — prints the commit of galax-io/demo-repository whose versions were checked together.
#
# It is the commit of the latest finished canary on main, and only when that canary is green: templates-gatling takes the
# versions of the Galaxio libraries from it, galaxio-evals also the version of the images (BCKLG-1657). Runs on push, on schedule and by hand count; a first run that is
# not finished or was cancelled does not. A run started again and not finished refuses: it was red.
#
# Exit 0: the commit on stdout. Exit 3: the canary is not green, the reason on stderr. Exit 1: it cannot be read.

set -euo pipefail

repository=galax-io/demo-repository
artifacts=(gatling-picatinny gatling-kafka-plugin gatling-jdbc-plugin gatling-amqp-plugin)

die() {
  printf 'verified-demo: %s\n' "$1" >&2
  exit "${2:-1}"
}

runs="$(gh api "repos/$repository/actions/workflows/canary.yml/runs?branch=main&per_page=30")" ||
  die "cannot read the canary runs of $repository"

last="$(jq -r '
  [.workflow_runs[]
    | select(.head_branch == "main")
    | select(.event == "push" or .event == "schedule" or .event == "workflow_dispatch")
    | . + {unfinished: (.status != "completed" or .conclusion == "cancelled")}
    | select((.unfinished and .run_attempt == 1) | not)]
  | sort_by(.created_at) | last // empty
  | [(if .unfinished then "started again and not finished" else .conclusion end), .head_sha, .html_url] | @tsv
' <<<"$runs" 2>/dev/null)" || die "cannot read the answer about the canary runs of $repository"
[ -n "$last" ] || die "no finished canary on main of $repository"

IFS=$'\t' read -r outcome commit url <<<"$last"
case "$outcome" in
success) ;;
failure | timed_out | "started again and not finished") die "the canary is $outcome $url" 3 ;;
*) die "the canary is $outcome $url" ;;
esac
[[ "$commit" =~ ^[0-9a-f]{40}$ ]] || die "cannot read the commit of $url"

versions="$(gh api -H 'Accept: application/vnd.github.raw' \
  "repos/$repository/contents/project/Dependencies.scala?ref=$commit")" ||
  die "cannot read project/Dependencies.scala of $repository at $commit"
versions="$(sed 's#//.*##' <<<"$versions")"
for artifact in "${artifacts[@]}"; do
  count="$({ grep -oE "\"$artifact\" % \"[0-9]+\.[0-9]+\.[0-9]+\"" <<<"$versions" || true; } | wc -l | tr -d ' ')"
  [ "$count" = 1 ] || die "project/Dependencies.scala at $commit names $artifact $count times, not once"
done

image=galaxioteam/gatling-sbt-runtime
compose="$(gh api -H 'Accept: application/vnd.github.raw' "repos/$repository/contents/docker-compose.yml?ref=$commit")" ||
  die "cannot read docker-compose.yml of $repository at $commit"
count="$(grep -cE "^ *image: $image:[0-9]+-[0-9]+\.[0-9]+\.[0-9]+$" <<<"$compose" || true)"
[ "$count" = 1 ] || die "docker-compose.yml at $commit names $image $count times, not once"

printf '%s\n' "$commit"
