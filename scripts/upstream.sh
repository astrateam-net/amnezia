#!/usr/bin/env bash
# Refresh the read-only reference clones in .upstream/.
#
# They are never built from and never committed (see .gitignore) - they exist so
# you can read upstream code locally instead of browsing GitHub, and so the first
# build of an app does not have to fetch the whole history again.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$root/.upstream"

for recipe in "$root"/apps/*/app.env; do
  app="$(basename "$(dirname "$recipe")")"
  # shellcheck source=/dev/null
  . "$recipe"

  target="$root/.upstream/$app"
  if [ -d "$target/.git" ]; then
    echo "==> fetching $app"
    git -C "$target" fetch --prune --prune-tags --tags --force origin
  else
    echo "==> cloning $app"
    git clone "$UPSTREAM_URL" "$target"
  fi
done
