#!/usr/bin/env bash
# Brings the checked out pull request branch up to date: merges main, and sets the next module version
# if the branch delivers a new build. Commits the result, without pushing it.
# Usage: update-branch.sh <branch>
set -euo pipefail

branch=$1
scripts=$(cd "$(dirname "$0")" && pwd)
csproj=src/PoSh.FluidTemplateEngine.csproj
read_version() { sed -nE 's|.*<Version>([^<]+)</Version>.*|\1|p'; }
set_version() {
  "$scripts/set-module-version.sh" "$1"
  git add "$csproj" PoSh.FluidTemplateEngine.psd1
}
# [skip ci]: the calling workflow tests this commit, and GitHub would create another run waiting for approval.
# [dependabot skip]: lets Dependabot keep rebasing its branch.
commit() { git commit --quiet -m "$1" -m "[skip ci] [dependabot skip]"; }

message="chore: merge main into $branch"
if ! git merge-base --is-ancestor origin/main HEAD; then
  # Same version on both sides, so that the version lines never conflict
  set_version "$(git show "origin/main:$csproj" | read_version)"
  git diff --cached --quiet || commit "chore(release): align version with main"

  if ! git merge --quiet --no-ff --no-commit origin/main; then
    git merge --abort
    echo "Conflicts with main must be resolved manually" >&2
    exit 1
  fi
fi

if "$scripts/delivers-build.sh" "$branch"; then
  version=$("$scripts/next-version.sh")
  if [ "$(read_version < "$csproj")" != "$version" ]; then
    set_version "$version"
    message="chore(release): set version to $version"
  fi
fi

if git rev-parse -q --verify MERGE_HEAD > /dev/null || ! git diff --cached --quiet; then
  commit "$message"
fi
