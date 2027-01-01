#!/usr/bin/env bash
set -euo pipefail

workspace_root="$(git rev-parse --show-toplevel 2>/dev/null || pwd -P)"
repos=("$workspace_root" "$workspace_root/scphub" "$workspace_root/scphub-backend" "$workspace_root/tools")

failed=0

printf "%-55s %-18s %-10s %s\n" "WORKTREE" "BRANCH" "SYNC" "STATUS"
printf "%-55s %-18s %-10s %s\n" "-------------------------------------------------------" "------------------" "----------" "------"

seen_paths=""

check_one() {
  local wt="$1"
  if [[ "$seen_paths" == *"|$wt|"* ]]; then
    return 0
  fi
  seen_paths="${seen_paths}|${wt}|"

  if [[ ! -d "$wt" ]]; then
    printf "%-55s %-18s %-10s %s\n" "$wt" "MISSING" "-" "DIR_NOT_FOUND"
    failed=1
    return 0
  fi

  local branch status sync ahead behind
  branch="$(git -C "$wt" symbolic-ref --short -q HEAD 2>/dev/null || echo "DETACHED")"
  status="$(git -C "$wt" status --porcelain 2>/dev/null || echo "ERROR")"

  sync="OK"
  if [[ "$branch" == "main" ]]; then
    if git -C "$wt" rev-parse --verify origin/main >/dev/null 2>&1; then
      ahead="$(git -C "$wt" rev-list --count origin/main..HEAD 2>/dev/null || echo "?")"
      behind="$(git -C "$wt" rev-list --count HEAD..origin/main 2>/dev/null || echo "?")"
      if [[ "$ahead" != "0" || "$behind" != "0" ]]; then
        sync="+${ahead}/-${behind}"
        failed=1
      fi
    else
      sync="NO_ORIGIN"
      failed=1
    fi
  else
    sync="NOT_MAIN"
    failed=1
  fi

  local state="CLEAN"
  if [[ -n "$status" ]]; then
    state="DIRTY"
    failed=1
  fi

  printf "%-55s %-18s %-10s %s\n" "$wt" "$branch" "$sync" "$state"
  if [[ -n "$status" ]]; then
    printf "%s\n" "$status" | sed 's/^/    /'
  fi
}

for repo in "${repos[@]}"; do
  if [[ ! -e "$repo/.git" ]]; then
    printf "%-55s %-18s %-10s %s\n" "$repo" "MISSING" "-" "NO_GIT"
    failed=1
    continue
  fi

  # Check primary working directory of the repo/submodule itself first.
  check_one "$repo"

  # Enumerate any additional worktrees registered under this repo.
  while IFS= read -r line; do
    if [[ "$line" == worktree\ * ]]; then
      wt_path="${line#worktree }"
      # Skip bare .git/modules/* metadata pseudo-paths reported by submodule gitdirs.
      if [[ "$wt_path" == */.git/modules/* ]]; then
        continue
      fi
      check_one "$wt_path"
    fi
  done < <(git -C "$repo" worktree list --porcelain)
done

if (( failed != 0 )); then
  echo "" >&2
  echo "ERROR: One or more git worktrees are dirty, off main, or out of sync with origin/main." >&2
  exit 1
fi

echo ""
echo "All git worktrees are clean on main and synced with origin/main."
