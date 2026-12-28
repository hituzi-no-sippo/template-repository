# `scripts/release.sh` and `scripts/release-notes.sh`, with a local remote and a fake `gh`.
# Run them with `go-task release:test`.

setup() {
  local root
  root=$(realpath "$BATS_TEST_DIRNAME/..")

  # Ignore the user's git settings, such as signing and the hooks.
  export XDG_CONFIG_HOME="$BATS_TEST_TMPDIR/config"
  export GIT_CONFIG_GLOBAL="$XDG_CONFIG_HOME/git/config" GIT_CONFIG_NOSYSTEM=1
  mkdir -p "$XDG_CONFIG_HOME/git"
  # Do not let the environment of a hook point git at another repository.
  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
  git config --global user.name test
  git config --global user.email test@example.com
  git config --global init.defaultBranch main

  git init --quiet --bare "$BATS_TEST_TMPDIR/remote.git"
  git init --quiet "$BATS_TEST_TMPDIR/source"
  cd "$BATS_TEST_TMPDIR/source" || return 1
  cp -R "$root"/{aqua.yaml,aqua-checksums.json,imports,Taskfile.yml,cliff.toml,scripts} .
  git add .
  git commit --quiet --message 'feat: add the first files'
  git remote add origin "$BATS_TEST_TMPDIR/remote.git"
  git push --quiet origin main
  echo 'The first release. The word TODO alone is fine.' >"$BATS_TEST_TMPDIR/notes.md"

  export GH_LOG="$BATS_TEST_TMPDIR/gh.log" GH_CONCLUSION=success
  : >"$GH_LOG.releases"
  mkdir "$BATS_TEST_TMPDIR/bin"
  cat >"$BATS_TEST_TMPDIR/bin/gh" <<'EOF'
#!/bin/sh
echo "$*" >>"$GH_LOG"
case "$1 $2" in
'repo view') echo example/project ;;
'release view') grep -qx "$3" "$GH_LOG.releases" ;;
'release create')
  cat >"$GH_LOG.notes"
  [ "${GH_CREATE_STATUS:-0}" -eq 0 ] || exit "$GH_CREATE_STATUS"
  echo "$3" >>"$GH_LOG.releases"
  ;;
'release list')
  for jq; do :; done
  tac "$GH_LOG.releases" | head -n 2 | jq -R '{tagName: .}' | jq -s . | jq -r "$jq"
  ;;
api*) echo "$GH_CONCLUSION" ;;
*) exit 1 ;;
esac
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/gh"
  export PATH="$BATS_TEST_TMPDIR/bin:$PATH"
}

# Run a command and require the exit status $1. Print the output when it differs.
# shellcheck disable=SC2154 # bats' run sets $status and $output
expect_status() {
  local expected=$1
  shift
  run "$@"
  if [ "$status" -ne "$expected" ]; then
    printf 'command: %s\nexpected status: %s\nactual status: %s\noutput:\n%s\n' \
      "$*" "$expected" "$status" "$output" >&2
    return 1
  fi
}

# Require $1 to equal $2, and print the difference.
expect_equal() {
  diff -u --label expected --label actual <(printf '%s\n' "$2") <(printf '%s\n' "$1") >&2
}

# Require the output of the last `run` to contain $1.
# shellcheck disable=SC2154 # bats' run sets $output
expect_output() {
  if [[ $output != *"$1"* ]]; then
    printf 'expected in the output: %s\noutput:\n%s\n' "$1" "$output" >&2
    return 1
  fi
}

# Require the remote to have no tag.
expect_no_tag() {
  expect_equal "$(git ls-remote --tags origin)" ''
}

# The commit of the tag $1 on the remote.
tagged_commit() {
  git ls-remote origin "refs/tags/$1^{}" | cut -f1
}

release() {
  scripts/release.sh "${1:-v0.1.0}" "$BATS_TEST_TMPDIR/notes.md"
}

# Merge a pull request with the title $1 on main, as GitHub does.
merge_pull_request() {
  git switch --quiet --create topic
  git commit --quiet --allow-empty --message 'feat: a commit inside the pull request'
  git switch --quiet main
  git merge --quiet --no-ff --message "Merge pull request #7 from example/topic

$1" topic
  git branch --quiet --delete topic
  git push --quiet origin main
}

@test "a release tags main and creates the GitHub release" {
  expect_status 0 release
  expect_equal "$(tagged_commit v0.1.0)" "$(git rev-parse main)"
  expect_equal "$(grep -c '^release create v0.1.0 --repo example/project --verify-tag' "$GH_LOG")" 1
}

@test "a release that stopped after the tag can run again" {
  GH_CREATE_STATUS=1 expect_status 1 release
  local tagged
  tagged=$(git rev-parse main)
  git commit --quiet --allow-empty --message 'chore: change main'
  git push --quiet origin main
  expect_status 0 release
  expect_equal "$(tagged_commit v0.1.0)" "$tagged"
  expect_status 0 release
  expect_output 'exists already'
}

@test "a local tag that was never pushed is replaced" {
  git tag v0.1.0
  git commit --quiet --allow-empty --message 'chore: change main'
  git push --quiet origin main
  expect_status 0 release
  expect_equal "$(tagged_commit v0.1.0)" "$(git rev-parse main)"
}

@test "a release stops when it cannot ask for the tags" {
  cat >"$BATS_TEST_TMPDIR/bin/git" <<EOF
#!/bin/sh
[ "\$1" != ls-remote ] || exit 128
exec $(command -v git) "\$@"
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin/git"
  expect_status 128 release
  rm "$BATS_TEST_TMPDIR/bin/git"
  expect_equal "$(git tag)" ''
  expect_no_tag
}

@test "the task takes notes relative to the current directory" {
  mkdir sub
  cp "$BATS_TEST_TMPDIR/notes.md" sub/draft.md
  cd sub
  expect_status 0 aqua exec -- go-task release VERSION=v0.1.0 NOTES=draft.md
  expect_equal "$(head -n 1 "$GH_LOG.notes")" "$(head -n 1 draft.md)"
}

@test "nothing is tagged when the CI has not passed" {
  GH_CONCLUSION=failure expect_status 1 release
  expect_output 'has not passed'
  GH_CONCLUSION='' expect_status 1 release
  expect_output 'no result'
  expect_no_tag
}

@test "nothing is tagged with a wrong version or unfinished notes" {
  expect_status 1 release 0.1.0
  expect_output 'is not a version'
  scripts/release-notes.sh v0.1.0 >"$BATS_TEST_TMPDIR/notes.md"
  expect_status 1 release
  expect_output 'still has a TODO'
  echo ' ' >"$BATS_TEST_TMPDIR/notes.md"
  expect_status 1 release
  expect_output 'has no release notes'
  # A directory is not empty, but it has no text.
  expect_status 1 scripts/release.sh v0.1.0 "$BATS_TEST_TMPDIR"
  expect_no_tag
}

@test "the release lists the merged pull requests by their titles" {
  merge_pull_request 'feat: come before the first release'
  expect_status 0 release
  expect_equal "$(cat "$GH_LOG.notes")" "$(cat "$BATS_TEST_TMPDIR/notes.md")"
  merge_pull_request 'fix: repair a page'
  merge_pull_request 'refactor!: rename an option'
  merge_pull_request 'feat(search): add a filter'
  merge_pull_request 'deps: update a library'
  merge_pull_request 'ci: change a job'
  merge_pull_request 'Revert "feat: add a filter"'
  merge_pull_request 'Change something'
  merge_pull_request 'unknown: use a type that does not exist'
  git commit --quiet --allow-empty --message 'feat: a commit without a pull request'
  git push --quiet origin main
  local changes='## Changes

### Breaking changes

- rename an option (#7)

### Features

- search: add a filter (#7)

### Fixes

- repair a page (#7)

### Dependencies

- update a library (#7)

### Reverts

- Revert "feat: add a filter" (#7)

### Other

- Change something (#7)
- use a type that does not exist (#7)'
  # A tag without a release does not start a new list.
  git tag --annotate --message v0.1.1 v0.1.1 HEAD~2
  # The draft uses the tag on GitHub, not a local one that differs.
  git tag --force --annotate --message wrong v0.1.0 HEAD
  expect_status 0 aqua exec -- go-task release:notes VERSION=v0.2.0
  expect_output "$changes"
  GH_CREATE_STATUS=1 expect_status 1 release v0.2.0
  # A pull request that is merged after the tag belongs to the next release.
  merge_pull_request 'feat: come after the tag'
  git tag --delete v0.2.0
  expect_status 0 release v0.2.0
  expect_equal "$(cat "$GH_LOG.notes")" "$(cat "$BATS_TEST_TMPDIR/notes.md")

$changes"
  # The list of a version stays the same after its release.
  expect_status 0 scripts/release-changes.sh v0.2.0 v0.2.0
  expect_output "$changes"
}
