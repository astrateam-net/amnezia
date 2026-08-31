#!/usr/bin/env bash
# Decide what to build and print a GitHub Actions matrix:
#
#   [{"app":"amneziawg-go","ref":"v3.1.20260828","release":true}]
#
#   scripts/plan.sh check                 # upstream tags we have not released yet
#   scripts/plan.sh build                 # dry-run build of every recipe
#   scripts/plan.sh release <app> [ref]   # publish on demand
#
# The same script runs locally, so you can see exactly what CI will decide.
set -euo pipefail

mode="${1:?usage: $0 <check|build|release> [app] [ref]}"
app_filter="${2:-}"
ref_override="${3:-}"

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo="${GITHUB_REPOSITORY:-$(gh repo view --json nameWithOwner --jq .nameWithOwner 2>/dev/null || true)}"

entries=()
for recipe in "$root"/apps/*/app.env; do
  app="$(basename "$(dirname "$recipe")")"
  [ -z "$app_filter" ] || [ "$app_filter" = "$app" ] || continue

  ref="$ref_override"
  [ -n "$ref" ] || ref="$("$root/scripts/latest-ref.sh" "$app")"

  case "$mode" in
    build)
      entries+=("{\"app\":\"$app\",\"ref\":\"$ref\",\"release\":false}")
      ;;
    release)
      entries+=("{\"app\":\"$app\",\"ref\":\"$ref\",\"release\":true}")
      ;;
    check)
      if [ -n "$repo" ] && gh release view "$ref" --repo "$repo" >/dev/null 2>&1; then
        echo "$app @ $ref - already released, skipping" >&2
      else
        echo "$app @ $ref - not released yet, queuing a build" >&2
        entries+=("{\"app\":\"$app\",\"ref\":\"$ref\",\"release\":true}")
      fi
      ;;
    *)
      echo "unknown mode: $mode" >&2
      exit 2
      ;;
  esac
done

printf '[%s]\n' "$(IFS=,; echo "${entries[*]:-}")"
