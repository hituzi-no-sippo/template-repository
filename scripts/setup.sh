#!/usr/bin/env bash
# Install the tools and the git hooks of this clone.
# Run it again when it stops in the middle: every step can run twice.
# Usage: scripts/setup.sh
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail() {
  printf 'setup: %s\n' "$*" >&2
  exit 1
}

# Without the hooks, git commits without a word, so say it whatever stopped the setup.
report_failure() {
  local status=$?
  [ "$status" -eq 0 ] && return
  printf '\nsetup: FAILED. The git hooks are not ready, so commits may not be checked.\n' >&2
  printf 'setup: Fix the error above, and run the setup again before you commit.\n' >&2
}
trap report_failure EXIT

# The hooks run the first hk in PATH, which can be another one than the hk of this repository.
check_hk() {
  local expected found path
  expected=$(aqua exec -- hk --version)
  path=$(command -v hk) ||
    fail "hk is not in PATH. Put the bin directory of aqua first in PATH: $(aqua root-dir)/bin"
  found=$(hk --version) || found='a version that does not run'
  [ "$found" = "$expected" ] ||
    fail "PATH finds $path ($found) before the hk of this repository ($expected)." \
      "Remove it, or put the bin directory of aqua first in PATH: $(aqua root-dir)/bin"
}

# hk compares the commits to push with origin/HEAD, to look for secrets in them.
set_origin_head() {
  local branch
  # `git clone` has set it.
  git rev-parse --verify --quiet refs/remotes/origin/HEAD >/dev/null && return
  if ! git remote get-url origin >/dev/null 2>&1; then
    echo 'setup: There is no remote "origin" yet. After you add it and push, run the setup again.'
    return
  fi
  # Asks the remote, which fails without a network or credentials.
  GIT_TERMINAL_PROMPT=0 timeout --foreground 30 git remote set-head origin --auto && return
  for branch in main master; do
    git remote set-head origin "$branch" 2>/dev/null && return
  done
  echo 'setup: Could not find the default branch of origin. After you push or fetch it, run the setup again.'
}

# Whether git runs hk for every event, which `hk install` does not check.
hooks_ready() {
  local event listed script
  for event in pre-commit commit-msg pre-push; do
    # Git 2.54 and later read the hooks from the config, and list a disabled one with a prefix.
    listed=$(git hook list "$event" 2>/dev/null) || listed=
    grep --quiet --line-regexp "hk-$event" <<<"$listed" && continue
    script=$(git rev-parse --git-path "hooks/$event")
    [ -x "$script" ] && grep --quiet "hk run $event" "$script" || return 1
  done
}

aqua install
check_hk

if [ -f mise.toml ]; then
  command -v mise >/dev/null || fail 'mise is not in PATH. Install it as the README says.'
  mise trust mise.toml
  mise install
fi

set_origin_head

hk install
# `hk install` skips this clone when the global git config has any hook of hk, even for only one event.
hooks_ready || hk install --force-local
hooks_ready ||
  fail 'git does not run the hooks of hk. Remove core.hooksPath or hook.hk-*.enabled from the git config.' \
    'To find them, run: git config --show-origin --get-regexp "hookspath|enabled"'
hk validate

echo 'setup: Done. The git hooks check every commit and push.'
