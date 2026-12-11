#!/bin/zsh
# Keeps the Phone branch and the Watch branch together, on this Mac only. It never pushes.
#   zsh app/tools/sync-branches.sh           brings them together (run by the post-commit hook)
#   zsh app/tools/sync-branches.sh --check   only says whether the Watch branch has work the Phone branch lacks;
#                                            fails if it has (run by the pre-push hook and testflight.sh)
#
# 1. Watch work the Phone branch lacks is merged into the Phone branch, in the Phone checkout.
#    The merge is tried in memory first: if the two disagree, nothing is touched and it says which files.
# 2. The Watch branch then moves forward to the Phone branch, so new Watch work starts from the latest app.
# Git refuses either step on its own if it would overwrite unsaved changes in that checkout;
# then it says so and leaves it for the next commit.
# While tools/testflight.sh is running it does nothing, so the files can't change under the archive.
# Set PUGGLE_NO_SYNC=1 to skip it for one command.
# The hooks live in .git/hooks, which git doesn't track; copies are in app/tools/githooks. On a new Mac:
#   cp app/tools/githooks/* .git/hooks/

phone=claude/baby-tracking-app-spec-fhtvex
watch=claude/watch-9e2c52

[[ -n "$PUGGLE_NO_SYNC" ]] && exit 0
# Inside a hook git points these at the committing checkout; the other checkout needs its own.
cd "$(git rev-parse --show-toplevel)" || exit 0
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX GIT_OBJECT_DIRECTORY
git rev-parse --verify -q "refs/heads/$watch" >/dev/null || exit 0
git rev-parse --verify -q "refs/heads/$phone" >/dev/null || exit 0

checkout_of() {  # the folder where a branch is checked out, if any
  git worktree list --porcelain | awk -v b="branch refs/heads/$1" '/^worktree /{w=substr($0,10)} $0==b{print w}'
}

missing=$(git rev-list --count "refs/heads/$phone..refs/heads/$watch")

if [[ "$1" == "--check" ]]; then
  if (( missing > 0 )); then
    echo "The Watch branch has $missing commit(s) the Phone branch lacks. Run: zsh app/tools/sync-branches.sh"
    exit 1
  fi
  exit 0
fi

# A TestFlight archive is building from one of the checkouts: move nothing until it has finished.
lock="$(cd "$(git rev-parse --git-common-dir)" && pwd)/puggle-archive.lock"
if [[ -f "$lock" ]] && kill -0 "$(<"$lock")" 2>/dev/null; then
  echo "Branch sync: a TestFlight build is running, so the branches were left as they are. Run this again after it: zsh app/tools/sync-branches.sh"
  exit 0
fi

export PUGGLE_NO_SYNC=1
phone_dir=$(checkout_of $phone)
watch_dir=$(checkout_of $watch)

if (( missing > 0 )); then
  if ! git merge-tree --write-tree --name-only "refs/heads/$phone" "refs/heads/$watch" >/dev/null 2>&1; then
    echo "Branch sync: the Watch branch's $missing new commit(s) clash with the Phone branch. Nothing was merged."
    echo "Files that clash:"
    git merge-tree --write-tree --name-only "refs/heads/$phone" "refs/heads/$watch" 2>/dev/null | sed -n '2,/^$/p' | sed '/^$/d;s/^/  /'
    echo "Merge it by hand in the Phone checkout: git merge $watch"
    exit 0
  fi
  if [[ -z "$phone_dir" ]]; then
    echo "Branch sync: the Phone branch isn't checked out anywhere, so the Watch work wasn't merged."
    exit 0
  fi
  if git -C "$phone_dir" merge --no-edit -q -m "Bring in the Watch branch's latest work" "$watch" >/dev/null 2>&1; then
    echo "Branch sync: merged $missing Watch commit(s) into the Phone branch. Not pushed."
  else
    git -C "$phone_dir" merge --abort >/dev/null 2>&1
    echo "Branch sync: unsaved changes in the Phone checkout are in the way, so the Watch work wasn't merged yet."
    exit 0
  fi
fi

behind=$(git rev-list --count "refs/heads/$watch..refs/heads/$phone")
if (( behind > 0 )); then
  if [[ -z "$watch_dir" ]]; then
    git update-ref "refs/heads/$watch" "refs/heads/$phone" && echo "Branch sync: the Watch branch now matches the Phone branch."
  elif git -C "$watch_dir" merge --ff-only -q "$phone" >/dev/null 2>&1; then
    echo "Branch sync: the Watch branch caught up with the Phone branch ($behind commit(s)). Not pushed."
  else
    echo "Branch sync: unsaved changes in the Watch checkout are in the way, so it's still $behind commit(s) behind."
  fi
fi
exit 0
