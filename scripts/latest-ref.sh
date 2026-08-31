#!/usr/bin/env bash
# Print the newest release tag of an app's upstream.
#
#   scripts/latest-ref.sh amneziawg-go   ->   v3.1.20260828
#
# Uses the working copy under .build/<app> when it exists (offline friendly),
# otherwise asks the upstream over the network.
set -euo pipefail

app="${1:?usage: $0 <app>}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
recipe="$root/apps/$app"

[ -f "$recipe/app.env" ] || { echo "no such recipe: apps/$app/app.env" >&2; exit 1; }
# shellcheck source=/dev/null
. "$recipe/app.env"

if [ -d "$root/.build/$app/.git" ]; then
  tags="$(git -C "$root/.build/$app" for-each-ref --format='%(refname:strip=2)' refs/tags)"
else
  tags="$(git ls-remote --tags --refs "$UPSTREAM_URL" | awk '{ sub("refs/tags/", "", $2); print $2 }')"
fi

ref="$(printf '%s\n' "$tags" | grep -E "$UPSTREAM_REF_PATTERN" | sort -V | tail -1)"
[ -n "$ref" ] || { echo "no tag matched $UPSTREAM_REF_PATTERN" >&2; exit 1; }

printf '%s\n' "$ref"
