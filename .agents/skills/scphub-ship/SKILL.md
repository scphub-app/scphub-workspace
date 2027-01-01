---
name: scphub-ship
description: >-
  Orchestrates end-to-end SCPHub delivery from requirement through implementation,
  independent code review, build/unit/UI QA testing, multi-repo GitHub PR sync with
  squash auto-merge, and Fastlane iOS + macOS App Store submission. Use when the user
  or another agent requests implementing a feature or fix and shipping it to GitHub,
  TestFlight, or the App Store.
---

# SCPHub End-to-End Ship Workflow

Coordinate the four specialized SCPHub skills in strict sequence. Do not skip gates.

## Delivery Modes

Determine the target endpoint from the request:

- **`dev-only`**: Implementation → CR → QA & UI tests → GitHub PR sync (stop before App Store upload).
- **`testflight`**: All of the above → Fastlane iOS + macOS TestFlight upload (stop before App Store submission).
- **`appstore`**: Full pipeline through App Store submission for **both iOS and macOS**.

## Release Confirmation Gate

- **Default (semi-automatic)**: Complete implementation, CR, QA/UI tests, GitHub PR sync, and TestFlight upload (`platforms:ios,macos wait:true`), then **STOP** and present a concise release summary (changes, PR links, CI status, test/UI results, version/build, trilingual What's New, screenshot + Product Page Header / Search Results creative asset update status). Wait for user confirmation before submitting for review.
- **Full-auto override**: Only when the user explicitly authorizes immediate submission (e.g. `"直接提审"` or unambiguous equivalent), proceed directly to `submit_release` with `submit:true` for both iOS and macOS.

## Pre-Flight Check

Before editing any file, run:

```bash
./dev check-clean
```

If any worktree is dirty or not on `main`, stop and clarify with the user before proceeding (never silently discard or mix unrelated changes).

## Pipeline Steps

1. **Implement & Independent CR** — follow [scphub-implement-and-cr](../scphub-implement-and-cr/SKILL.md).
   - Implement the requirement across the relevant submodules (`scphub/`, `scphub-backend/`, `tools/`) and/or root assets (`AppStoreAssets/`).
   - Bump `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` on the `scphub` target only when shipping `testflight` or `appstore`.
   - Run an independent read-only subagent code review on the full `git diff`. Resolve all Blocker and Major findings before continuing.

2. **Build, Unit/Integration & UI Tests** — follow [scphub-qa-and-ui-test](../scphub-qa-and-ui-test/SKILL.md).
   - Run `./dev build`, `./dev build-macos`, `./dev test`, and `./dev ui-test` (plus `./dev ui-test-macos` when macOS UI changed).
   - Inspect captured screenshots/attachments for layout, clipping, or untranslated keys.
   - If any build or test fails, return to Step 1, fix, and re-run affected CR + QA checks.

3. **Multi-Repo GitHub PR Sync** — follow [scphub-git-sync](../scphub-git-sync/SKILL.md).
   - Sync modified private submodules FIRST (`scphub`, `scphub-backend`, `tools`) via PR + squash auto-merge to `main`.
   - Sync root `scphub-workspace` SECOND with updated gitlinks and assets, verifying `check-root-hygiene.sh`, `validate-submodules.sh`, and `integration-gate` CI pass.
   - Confirm `./dev check-clean` exits `0`.

4. **App Store Release (for `testflight` / `appstore` modes)** — follow [scphub-appstore-release](../scphub-appstore-release/SKILL.md).
   - Check Fastlane & `.local/asc.env` prerequisites and confirm `scphub/fastlane/metadata/` baseline exists.
   - Update localized metadata (`zh-Hans`, `en-US`, `ja`) and conditionally refresh screenshots and Product Page Header / Search Results creative assets if visible UI, brand visuals, or store messaging changed (or when requested).
   - Upload iOS + macOS builds via `./dev fastlane upload_beta platforms:ios,macos wait:true`.
   - Respect the Release Confirmation Gate above before invoking `submit_release`.
   - If metadata was updated during release, commit and merge those changes via `scphub-git-sync` and re-run `./dev check-clean`.

## Content-Pack / Backend Guardrail

If a requirement touches Cloudflare Workers (`scphub-backend`) or site content packs (`tools/release`), respect the existing manual production confirmation gates documented in [README.md](../../../README.md). Never overwrite production R2 indices automatically without explicit approval.

## Final Delivery Report

Always conclude with a compact summary covering:
- **Requirement & changes**: key files/modules changed per repo.
- **CR summary**: independent reviewer findings resolved (Blocker/Major/Minor counts).
- **QA & UI test results**: iOS/macOS builds, `./dev test`, `./dev ui-test` (+ screenshots inspected).
- **GitHub PRs & CI**: PR URLs, merge commits, `integration-gate` status, and release tag if created.
- **App Store Connect**: version & build number, platforms (`iOS + macOS`), metadata/screenshots/creative assets (Header & Search Results) status, current state (`TestFlight Ready` / `Waiting for Review`).
- **Worktree hygiene**: confirmation that `./dev check-clean` exited `0` across all worktrees.
