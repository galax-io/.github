#!/usr/bin/env bash
# install-hooks.sh — point this clone's git hooks at .githooks/, so every commit is formatted as it is made.

set -euo pipefail

root="$(git rev-parse --show-toplevel)"
git -C "$root" config core.hooksPath .githooks
chmod +x "$root/.githooks/"*
echo "hooks: core.hooksPath=.githooks"
echo "pre-commit formats with lefthook (lefthook.yml): brew install lefthook"
