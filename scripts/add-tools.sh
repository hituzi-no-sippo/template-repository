#!/usr/bin/env bash
# Copy imports/<kind>.yaml from the version of hk-config that hk.pkl reads, and install its tools.
# Usage: scripts/add-tools.sh <kind>
set -euo pipefail

kind=${1:?Usage: scripts/add-tools.sh <kind>}
hk_config=https://github.com/hituzi-no-sippo/hk-config

cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail() {
  printf 'tools:add: %s\n' "$*" >&2
  exit 1
}

[[ $kind =~ ^[a-z][a-z-]*$ ]] || fail "KIND must be the name of a file in imports/ of hk-config, such as python: $kind"

tag=$(sed -nE 's|^amends ".*/hituzi-no-sippo/hk-config@([^/]+)/presets\.pkl"$|\1|p' hk.pkl)
[ -n "$tag" ] || fail 'hk.pkl does not amend presets.pkl of hk-config.'

file=imports/$kind.yaml
copy=$(mktemp)
trap 'rm -f "$copy"' EXIT
curl -sSfL --output "$copy" "$hk_config/raw/$tag/$file" ||
  fail "Could not download $file of hk-config $tag. Its kinds: $hk_config/tree/$tag/imports"

# The same content means that an earlier run stopped after the copy.
changes=$(git status --porcelain --untracked-files=all -- "$file")
cmp --silent "$copy" "$file" || [ -z "$changes" ] ||
  fail "$file has changes that are not committed. Commit them first, because the copy replaces the file."

# Not `mv`, which would keep the mode 600 of mktemp.
cat "$copy" >"$file"

aqua update-checksum
aqua install

# `git diff` prints nothing for a new file.
git status --short --untracked-files=all -- "$file" aqua-checksums.json
git --no-pager diff -- "$file"
