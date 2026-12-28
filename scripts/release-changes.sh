#!/usr/bin/env bash
# Print the pull requests that were merged after the release before <version>, up to <commit>.
# Print nothing for the first release, where everything is new.
# Fetch the tags first.
# Usage: scripts/release-changes.sh <version> <commit>
set -euo pipefail

usage='Usage: scripts/release-changes.sh <version> <commit>'
version=${1:?$usage}
commit=${2:?$usage}

cd "$(dirname "${BASH_SOURCE[0]}")/.."

previous=$(scripts/previous-release.sh "$version")
[ -n "$previous" ] || exit 0

# Through aqua, because a shim of mise can come first in PATH.
aqua exec -- git-cliff --config cliff.toml "$previous..$commit"
