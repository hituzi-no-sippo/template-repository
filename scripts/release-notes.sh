#!/usr/bin/env bash
# Print a draft of the release notes, with the pull requests merged in origin/main since the last release.
# Usage: scripts/release-notes.sh <version>
set -euo pipefail

version=${1:?Usage: scripts/release-notes.sh <version>}

cd "$(dirname "${BASH_SOURCE[0]}")/.."

# --force replaces a local tag that differs from the one on GitHub.
git fetch --quiet --tags --force origin main
changes=$(scripts/release-changes.sh "$version" "$(git rev-parse FETCH_HEAD)")

cat <<EOF
<!-- TODO: say what the users of this version must know or change, and remove this comment.
The task \`release\` adds the merged pull requests at the end. Now they are:

${changes:-None.}
-->
EOF
