#!/usr/bin/env bash
# install-hooks.sh — point this clone's git hooks at .githooks/, so every commit passes the format check.

set -euo pipefail

root="$(git rev-parse --show-toplevel)"
git -C "$root" config core.hooksPath .githooks
chmod +x "$root/.githooks/"*
echo "hooks: core.hooksPath=.githooks"
