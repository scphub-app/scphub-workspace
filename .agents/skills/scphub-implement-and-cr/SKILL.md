---
name: scphub-implement-and-cr
description: >-
  Implements SCPHub code changes following repository conventions and performs a
  mandatory independent subagent code review on the diff. Use when implementing a
  feature, bug fix, or release version bump in scphub, scphub-backend, or tools,
  or when asked to run a strict code review before QA.
---

# SCPHub Implementation & Independent Code Review

## Implementation Standards

1. **Follow project rules**: Read [scphub/AGENTS.md](../../../scphub/AGENTS.md) before editing `scphub/`.
   - Keep hard-coded project configuration values in `LocalConfig`.
   - Keep user-facing strings localized in all three supported languages (`zh-Hans`, `en`, `ja`).
   - Preserve both **iOS** and **macOS** compilation parity (guard UIKit/AppKit and AdMob/iOS-only APIs appropriately).
   - Respect Swift 5 with `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` and avoid `MainActor` deinit or cross-actor isolation crashes.
2. **Scope discipline**: Keep edits minimal and focused on the requested change. Do not commit secrets, `.p8` keys, `.local/asc.env`, or `GoogleService-Info.plist`.
3. **Version & build bump (when preparing a release)**:
   - Update only the `scphub` app target (never `scphubTests` or `scphubUITests`):
     ```bash
     ./dev fastlane bump_version version:<X.Y.Z> build:<N>
     ```
   - Omit `version:` to keep the current `MARKETING_VERSION`, or omit `build:` to auto-increment `CURRENT_PROJECT_VERSION` by 1.
   - If Fastlane is not installed yet, update only the two `scphub` target build configurations (`4334C2E92E58C63A00669CCA` and `4334C2EA2E58C63A00669CCA`) in `scphub/scphub.xcodeproj/project.pbxproj`.
4. **Branch discipline**: Create a dedicated feature branch (e.g. `feat/<slug>` or `fix/<slug>`) in each modified repo rather than committing directly to `main`.

## Mandatory Independent Code Review

Do **not** rely solely on self-review. After finishing implementation (and before running final QA/sync):

1. Capture the complete diff across every modified repo:
   ```bash
   git -C <repo> status --short
   git -C <repo> diff
   ```
   Include summaries of any newly created untracked files.
2. Invoke a **read-only `research` subagent** (independent reviewer role) with the requirement, affected repo paths, and full diff/file list. Instruct it to audit strictly for:
   - **Concurrency & lifecycle**: `MainActor` isolation, `deinit` crashes, retain cycles, SwiftUI state mutation warnings.
   - **Cross-platform regressions**: iOS vs. macOS API availability, window/sidebar/sheet navigation behavior.
   - **Localization & copy**: missing keys, hardcoded user-facing text, broken format specifiers across `zh-Hans`, `en`, `ja`.
   - **Correctness & edge cases**: offline/missing-pack behavior, empty states, error handling, backward compatibility.
   - **Security & repo hygiene**: secrets, credentials, unintended debug flags, files that violate `check-root-hygiene.sh`.
   - **Test coverage**: whether unit or UI tests cover the changed behavior.
3. Require the reviewer to classify each finding as:
   - **Blocker**: crash, data loss, security leak, broken build, or requirement failure.
   - **Major**: likely bug, regression, missing localization, or violated architecture rule.
   - **Minor**: readability, style, or small follow-up improvement.
4. **Gate**: Fix **100% of Blocker and Major** findings before moving to QA. Re-run a quick focused subagent review on the fix diff if substantive logic changed. Record Minor items deferred to the final report.
