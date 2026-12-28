#!/usr/bin/env bash
# Print the tag of the newest GitHub release other than <version>, or nothing before the first release.
# A tag alone does not count: its push or its release can have failed.
# Usage: scripts/previous-release.sh <version>
set -euo pipefail

version=${1:?Usage: scripts/previous-release.sh <version>}

cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Name the repository, because gh can choose another remote than origin in a fork.
repository=$(gh repo view "$(git remote get-url origin)" --json nameWithOwner --jq .nameWithOwner)

# The version can be the newest release, for a draft that is made after it.
gh release list --repo "$repository" --exclude-drafts --limit 2 --json tagName \
  --jq "[.[].tagName | select(. != \"$version\")] | first // empty"
