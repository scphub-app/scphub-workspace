---
name: scphub-qa-and-ui-test
description: >-
  Builds SCPHub for iOS and macOS, runs Node/Swift/XCTest unit and integration suites,
  executes scphubUITests smoke UI tests, and inspects captured screenshots for visual
  regressions. Use after code changes or during verification before pushing PRs or
  releasing.
---

# SCPHub QA & UI Testing

Run verification checks in order. Do not advance to GitHub sync or release while any required check is failing.

## 1. Dual-Platform Build Parity

```bash
./dev build
./dev build-macos
```

Both iOS Simulator and macOS builds must succeed cleanly.

## 2. Unit & Integration Tests

```bash
./dev test
```

This runs:
- `tools`: Node tests (`npm test`) and Swift `site-pack-builder` tests.
- `scphub-backend`: Worker Node tests (`npm test`).
- `scphub`: `scphubTests` XCTest suite on iOS Simulator.

If only a single module changed and you need fast iteration, run the targeted test first, then finish with the full relevant suite.

## 3. UI Smoke Tests

Run the dedicated offline UI smoke suite (uses bundled `cn.scppack` and `ScpData.json`, no login required):

```bash
./dev ui-test
```

When macOS UI code changed, also run:

```bash
./dev ui-test-macos
```

> **macOS TCC fallback**: Headless `xcodebuild test -destination platform=macOS` may fail if Automation/Accessibility permission is not granted to the host terminal. If blocked by TCC, report it explicitly, run the macOS build (`./dev build-macos`), and launch/verify the changed screen visually (or note manual verification needed).

## 4. Visual Screenshot Inspection

Extract and inspect the attachments (`01-launch-browse`, `02-search-results`, `03-article-reader`, and any failure attachment) from the latest `.xcresult` bundle in `$HOME/Library/Developer/Xcode/DerivedData/scphub-local/Logs/Test/`:

- Confirm no clipped/overlapping text, broken dark/light contrast, unexpected onboarding/paywall blocker, or raw untranslated localization keys.
- When marketing screenshots need updating for App Store release, follow the screenshot capture section of [scphub-appstore-release](../scphub-appstore-release/SKILL.md).

## 5. Failure Handling

If any build, unit test, or UI test fails:
1. Capture the failing log / `.xcresult` attachment / `debugDescription`.
2. Return to [scphub-implement-and-cr](../scphub-implement-and-cr/SKILL.md) to fix the root cause (never weaken assertions or delete tests just to make CI green).
3. Re-run the affected verification suite until green.
