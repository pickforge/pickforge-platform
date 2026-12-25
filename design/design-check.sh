#!/bin/sh
# Copy to tools/design-check.sh in an app. Runs the shared design checker at the
# revision pinned in design-system.json. Arguments go to the checker.
set -eu
cd "$(dirname "$0")/.."
sha=$(sed -n 's/.*"platform": *"\([0-9a-f]\{40\}\)".*/\1/p' design-system.json)
[ -n "$sha" ] || { echo "design-system.json has no platform revision" >&2; exit 2; }
cache=${XDG_CACHE_HOME:-$HOME/.cache}/pickforge-design
if [ ! -d "$cache/$sha" ]; then
  mkdir -p "$cache"
  part=$(mktemp -d "$cache/part.XXXXXX")
  trap 'rm -rf "$part"' EXIT
  git -C "$part" init -q
  # A commit id names its content, so a fetched revision cannot change later.
  git -C "$part" fetch -q --depth 1 https://github.com/pickforge/pickforge-platform.git "$sha"
  git -C "$part" checkout -q FETCH_HEAD
  [ "$(git -C "$part" rev-parse HEAD)" = "$sha" ]
  mv "$part" "$cache/$sha"
fi
node "$cache/$sha/packages/brand/scripts/design-check.mjs" "$@"
