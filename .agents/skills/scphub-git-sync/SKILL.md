---
name: scphub-git-sync
description: >-
  Commits, pushes, opens pull requests, enables squash auto-merge, validates CI gates,
  and guarantees all local git worktrees are clean on main across scphub,
  scphub-backend, tools, and scphub-workspace. Use whenever landing changes to GitHub
  or verifying workspace git hygiene.
---

# SCPHub Multi-Repo Git Sync (PR + Auto-Merge)

Follow the strict bottom-up order: **private submodules FIRST, public root workspace SECOND**. `scphub-workspace` CI rejects any gitlink SHA that is not already on the submodule's `main` branch.

## Pre-Check

Verify GitHub CLI authentication:

```bash
gh auth status
```

## Step 1: Land Modified Private Submodules First

For each modified submodule (`scphub`, `scphub-backend`, `tools`):

1. If `scphub` changed, verify LFS integrity:
   ```bash
   git -C scphub lfs fsck
   ```
2. Verify no secrets or transient artifacts are staged:
   - Never commit `.p8`, `.env`, `.local/asc.env`, `GoogleService-Info.plist`, `fastlane/build/`, `fastlane/screenshots-ios/`, `fastlane/screenshots-macos/`, `fastlane/creative-assets/`, `*.ipa`, `*.pkg`, or `*.dSYM.zip`.
3. Ensure changes are on a feature branch (not `main`), commit with a concise conventional message, and push:
   ```bash
   git -C <submod> push -u origin <branch>
   ```
4. Open a PR and merge with squash auto-merge:
   ```bash
   (cd <submod> && gh pr create --base main --head <branch> --title "<title>" --body "<summary>")
   (cd <submod> && gh pr merge --auto --squash --delete-branch)
   ```
   - If the repository has no required status checks and GitHub rejects `--auto` ("auto-merge is not enabled" / "no checks pending"), wait for any running checks to pass and run:
     ```bash
     (cd <submod> && gh pr merge --squash --delete-branch)
     ```
5. Wait until the PR is confirmed `MERGED`, then return locally to clean `main`:
   ```bash
   git -C <submod> checkout main
   git -C <submod> pull --ff-only
   git -C <submod> branch -D <branch> 2>/dev/null || true
   ```
6. Optional (for formal releases): tag `scphub` on `main` (e.g. `4.0.3`) and push the tag (`git -C scphub push origin <tag>`).

## Step 2: Land Root `scphub-workspace` PR Second

1. Create a feature branch in the workspace root (`git checkout -b <branch>`).
2. Stage intended root files and updated submodule gitlinks (`git add <paths> scphub scphub-backend tools` — only those that changed).
3. Run BOTH mandatory root guards (both must exit `0`):
   ```bash
   ./scripts/check-root-hygiene.sh
   ./scripts/validate-submodules.sh
   ```
4. Commit, push, open a PR, and enable squash auto-merge:
   ```bash
   git push -u origin <branch>
   gh pr create --base main --head <branch> --title "<title>" --body "<summary>"
   gh pr merge --auto --squash --delete-branch
   ```
5. Watch PR checks until `integration-gate` passes and the PR is `MERGED`:
   ```bash
   gh pr checks --watch
   ```
   If `--auto` was rejected because the repo does not enable auto-merge, wait for `integration-gate` to pass and run `gh pr merge --squash --delete-branch`.
6. Return local root workspace to clean `main`:
   ```bash
   git checkout main
   git pull --ff-only
   git branch -D <branch> 2>/dev/null || true
   ```

## Step 3: Mandatory Clean Worktree Verification

Always finish by running:

```bash
./.agents/skills/scphub-git-sync/scripts/check_worktrees_clean.sh
```

(Or `./dev check-clean`.) Every registered worktree across `scphub-workspace`, `scphub`, `scphub-backend`, and `tools` MUST report `main`, `OK` (synced with `origin/main`), and `CLEAN` (exit code `0`). If any extra temporary worktree exists, clean and remove it with `git worktree remove` only after confirming its work is merged.
