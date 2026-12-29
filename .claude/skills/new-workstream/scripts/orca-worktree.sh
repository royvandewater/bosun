#!/bin/bash

set -euo pipefail

die() {
  echo "$@" >&2
  exit 1
}

[ $# -ge 3 ] || die "Usage: orca-worktree.sh <repo> <branch> <--no-parent | --parent-worktree <selector>>"

project="$1"
branch="$2"
shift 2

repo=""
for candidate in \
  "$HOME/Projects/sibipro/bare/$project.git" \
  "$HOME/Projects/sibipro/bare/$project" \
  "$HOME/Projects/royvandewater/bare/$project.git" \
  "$HOME/Projects/royvandewater/bare/$project" \
  "$HOME/Projects/sibipro/$project.git" \
  "$HOME/Projects/sibipro/$project" \
  "$HOME/Projects/royvandewater/$project.git" \
  "$HOME/Projects/royvandewater/$project"; do
  if [ -f "$candidate/HEAD" ] || [ -e "$candidate/.git" ]; then
    repo="$candidate"
    break
  fi
done
[ -n "$repo" ] || die "No repo named $project under ~/Projects/sibipro or ~/Projects/royvandewater"

base="$(dirname "$repo")"
[ "$(basename "$base")" = "bare" ] && base="$(dirname "$base")"

if git -C "$repo" worktree list --porcelain | grep -Fxq "branch refs/heads/$branch"; then
  die "Branch $branch is already checked out in another worktree"
fi

repo_id="$(orca repo list --json | jq -r --arg path "$repo" '[.result.repos[] | select(.path == $path) | .id][0] // empty')"
if [ -z "$repo_id" ]; then
  repo_id="$(orca repo add --path "$repo" --json | jq -er .result.repo.id)"
fi

has_origin="false"
git -C "$repo" remote get-url origin >/dev/null 2>&1 && has_origin="true"

existing="true"
if git -C "$repo" show-ref --verify --quiet "refs/heads/$branch"; then
  sha="$(git -C "$repo" rev-parse "refs/heads/$branch")"
elif [ "$has_origin" = "true" ] && [ -n "$(git -C "$repo" ls-remote origin "refs/heads/$branch")" ]; then
  git -C "$repo" fetch origin "refs/heads/$branch" >&2
  sha="$(git -C "$repo" rev-parse FETCH_HEAD)"
else
  existing="false"
  if [ "$has_origin" = "true" ]; then
    git -C "$repo" fetch origin HEAD >&2
    sha="$(git -C "$repo" rev-parse FETCH_HEAD)"
  else
    sha="$(git -C "$repo" rev-parse HEAD)"
  fi
fi

created_branch="$branch"
[ "$existing" = "true" ] && created_branch="$branch-orca-tmp"

result="$(orca worktree create --repo "id:$repo_id" --name "${branch//\//-}" --branch "$created_branch" \
  --base-branch "$sha" --setup skip "$@" --json)" || die "$result"
worktree="$(jq -er .result.worktree.path <<<"$result")"
actual_branch="$(git -C "$worktree" branch --show-current)"

if [ "$existing" = "true" ]; then
  if git -C "$repo" show-ref --verify --quiet "refs/heads/$branch"; then
    git -C "$worktree" switch "$branch" >&2
  else
    git -C "$worktree" switch -c "$branch" "$sha" >&2
  fi
  git -C "$repo" branch -D "$actual_branch" >&2
elif [ "$actual_branch" != "$branch" ]; then
  die "Orca created branch $actual_branch instead of $branch in $worktree"
fi

app_dir="$worktree/apps/$(dirname "$branch")"
[ -d "$app_dir" ] && [ "$(dirname "$branch")" != "." ] || app_dir="$worktree"

setup="$base/worktrees/$project/setup.sh"
if [ ! -x "$setup" ]; then
  echo "No setup.sh at $setup; skipping." >&2
elif ! (cd "$app_dir" && "$setup") >&2; then
  echo "Worktree ready (setup failed): $worktree"
  exit 0
fi

echo "Worktree ready: $worktree"
