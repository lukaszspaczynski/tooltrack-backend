#!/bin/sh
# The ref the gate compares a branch with (docs/WORKFLOW.md 4b), in this order:
# - `GATE_BASE` when set (an explicit base always wins);
# - `origin/main` for a hotfix branch (`hotfix/*`, cut from main) and a release branch (`release/*`,
#   merged into main);
# - `origin/release/<version>` for a branch whose upstream is that release branch, as one created with
#   `git switch -c fix/<issue>-<slug> origin/release/<version>` has until cr-push pushes it;
# - `origin/develop` for every other branch (`origin/main` until develop exists on the remote).
# The first argument is the branch name (a full `refs/heads/...` ref works too); without one, the
# current branch.
if [ -n "$GATE_BASE" ]; then
  echo "$GATE_BASE"
  exit 0
fi
branch=${1:-$(git symbolic-ref --quiet --short HEAD 2>/dev/null)}
branch=${branch#refs/heads/}
case "$branch" in
  hotfix/* | release/*)
    echo origin/main
    exit 0
    ;;
esac
# The upstream from the branch's config, so the remote-tracking ref need not exist yet.
remote=$(git config --get "branch.$branch.remote" 2>/dev/null)
merge=$(git config --get "branch.$branch.merge" 2>/dev/null)
case "$remote $merge" in
  "origin refs/heads/release/"*) echo "origin/${merge#refs/heads/}" ;;
  *)
    if git rev-parse -q --verify "origin/develop^{commit}" >/dev/null 2>&1; then
      echo origin/develop
    else
      echo origin/main
    fi
    ;;
esac
