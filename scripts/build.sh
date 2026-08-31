#!/usr/bin/env bash
# Build an upstream project from the recipe in apps/<app>/.
# Identical path locally and in CI: what you see in dist/ is what gets released.
#
#   scripts/build.sh amneziawg-go                          # newest tag, build into dist/
#   scripts/build.sh amneziawg-go v3.1.20260828            # a specific tag or branch
#   scripts/build.sh amneziawg-go v3.1.20260828 --publish  # ... and publish a release
set -euo pipefail

usage() { echo "usage: $0 <app> [ref] [--publish]" >&2; exit 2; }

app="${1:-}"; [ -n "$app" ] || usage
shift

ref=""
publish=0
for arg in "$@"; do
  case "$arg" in
    --publish) publish=1 ;;
    -*)        usage ;;
    *)         ref="$arg" ;;
  esac
done

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
recipe="$root/apps/$app"
[ -f "$recipe/app.env" ] || { echo "no such recipe: apps/$app/app.env" >&2; exit 1; }
# shellcheck source=/dev/null
. "$recipe/app.env"

work="$root/.build/$app"
mirror="$root/.upstream/$app"   # read-only reference clone, used to save a full fetch

# 1. Working copy of the upstream sources.
mkdir -p "$root/.build"
if [ -d "$work/.git" ]; then
  git -C "$work" remote set-url origin "$UPSTREAM_URL"
  git -C "$work" fetch --prune --prune-tags --tags --force --quiet origin
else
  clone_args=()
  [ -d "$mirror/.git" ] && clone_args=(--reference-if-able "$mirror")
  git clone --quiet "${clone_args[@]}" "$UPSTREAM_URL" "$work"
fi

# 2. Pick what to build.
[ -n "$ref" ] || ref="$("$root/scripts/latest-ref.sh" "$app")"
echo "==> $app @ $ref"
git -C "$work" checkout --quiet --detach "refs/tags/$ref" 2>/dev/null \
  || git -C "$work" checkout --quiet --detach "origin/$ref" 2>/dev/null \
  || git -C "$work" checkout --quiet --detach "$ref"
git -C "$work" clean -xfdq

# goreleaser writes into the working copy; keeping it out of git's view stops Go
# from stamping the build as "+dirty" in the embedded VCS info.
echo "dist/" > "$work/.git/info/exclude"

# 3. Stamp the version. Upstream generates version.go in its Makefile from
#    `git describe` and hides it with assume-unchanged; we do exactly the same,
#    otherwise the binary reports the stale constant checked into the tree and
#    goreleaser refuses to build from a dirty worktree.
if [ -n "${VERSION_GO_FILE:-}" ]; then
  printf 'package main\n\nconst Version = "%s"\n' "$ref" > "$work/$VERSION_GO_FILE"
  git -C "$work" update-index --assume-unchanged "$VERSION_GO_FILE"
fi

# 4. Build.
goreleaser_args=(--clean --config "$recipe/goreleaser.yaml")
if [ "$publish" -eq 1 ]; then
  : "${GITHUB_TOKEN:?--publish needs GITHUB_TOKEN}"
  ( cd "$work" && goreleaser release "${goreleaser_args[@]}" )
else
  ( cd "$work" && goreleaser release --snapshot "${goreleaser_args[@]}" )
fi

# 5. Surface the artifacts in dist/ at the repo root, so nobody has to dig in .build/.
rm -rf "$root/dist"
cp -R "$work/dist" "$root/dist"
echo "==> artifacts in $root/dist"
find "$root/dist" -maxdepth 1 -type f -exec basename {} \; | sort | sed 's/^/    /'
