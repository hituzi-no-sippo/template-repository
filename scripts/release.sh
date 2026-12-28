#!/usr/bin/env bash
# Tag the newest commit of origin/main, and create the GitHub release.
# Run it again when it stops in the middle: it keeps what is already done.
# Usage: scripts/release.sh <version> <file with the release notes>
set -euo pipefail

usage='Usage: scripts/release.sh <version> <file with the release notes>'
version=${1:?$usage}
notes=$(realpath -- "${2:?$usage}")

cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail() {
  printf 'release: %s\n' "$*" >&2
  exit 1
}

[[ $version =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "$version is not a version such as v0.1.0."
# Read the file before anything is published, so that a file without a text cannot make an empty release.
text=$(<"$notes")
[[ $text == *[![:space:]]* ]] || fail "$notes has no release notes."
[[ $text != *'<!-- TODO'* ]] || fail "$notes still has a TODO."

# Name the repository, because gh can choose another remote than origin in a fork.
repository=$(gh repo view "$(git remote get-url origin)" --json nameWithOwner --jq .nameWithOwner)

# A tag that is already on GitHub stays, also when main has a new commit.
# Not inside the `if`, where a failure of git would count as no tag.
remote_tag=$(git ls-remote origin "refs/tags/$version")
if [ -z "$remote_tag" ]; then
  git fetch --quiet origin main
  commit=$(git rev-parse FETCH_HEAD)

  # `required` is a job in `.github/workflows/ci.yaml`.
  conclusion=$(gh api "repos/$repository/commits/$commit/check-runs?check_name=required&filter=latest" \
    --jq '[.check_runs[] | select(.app.slug == "github-actions") | .conclusion] | unique | join(",")')
  [ "$conclusion" = success ] || fail "The check \`required\` has not passed for $commit: ${conclusion:-no result}."

  # --force replaces a local tag that was never pushed, such as one from a run that stopped here.
  git tag --force --annotate --message "$version" "$version" "$commit"
  # Push only the tag. The hook cannot check a branch and a tag in one push.
  git push origin "refs/tags/$version"
fi

if gh release view "$version" --repo "$repository" >/dev/null 2>&1; then
  echo "The release $version exists already."
else
  # Also when the tag is from an earlier run. The list must match the tag, not the newest main.
  git fetch --quiet --tags --force origin
  changes=$(scripts/release-changes.sh "$version" "$version^{commit}")
  printf '%s\n\n%s\n' "$text" "$changes" |
    gh release create "$version" --repo "$repository" --verify-tag --title "$version" --notes-file -
fi
