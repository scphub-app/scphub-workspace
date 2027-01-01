---
name: scphub-appstore-release
description: >-
  Manages SCPHub iOS + macOS App Store releases using Fastlane: syncs localized
  metadata (zh-Hans, en-US, ja), conditionally refreshes screenshots, builds and uploads
  signed IPA/PKG binaries to TestFlight, and submits both platforms for App Store
  review with a semi-automatic confirmation gate unless explicitly told to submit directly.
---

# SCPHub App Store Release (Fastlane · iOS + macOS)

All Fastlane configuration lives in [scphub/fastlane/](../../../scphub/fastlane/README.md). Both **iOS** (`ios`) and **macOS** (`osx`) are built and submitted together under bundle ID `cc.swiftc.scphub` (Team `W59HG87MHT`).

## 1. Prerequisites Check

Verify Fastlane and App Store Connect API credentials exist locally:

```bash
command -v fastlane
test -f .local/asc.env
```

If either is missing, **stop cleanly** and ask the user to:
1. Install Fastlane: `brew install fastlane`.
2. Create `.local/asc.env` from `.local/asc.env.example` with `ASC_KEY_ID`, `ASC_ISSUER_ID`, and `ASC_KEY_FILEPATH` pointing to their `.p8` key outside git (mode `600`).

Never print, log, or commit `.p8` contents or API keys.

## 2. Metadata Baseline Safety Check

Before updating or uploading metadata, verify `scphub/fastlane/metadata/` contains locale directories (`zh-Hans`, `en-US`, `ja`).

If missing/empty, pull the live App Store Connect baseline FIRST so existing store copy is never wiped:

```bash
./dev fastlane sync_metadata_from_asc
```

Commit that baseline via [scphub-git-sync](../scphub-git-sync/SKILL.md) before modifying copy.

## 3. Update Localized Metadata

Update the relevant files under `scphub/fastlane/metadata/{zh-Hans,en-US,ja}/`:
- `release_notes.txt` (What's New — required for every version update)
- `description.txt`, `subtitle.txt`, `keywords.txt`, `promotional_text.txt` (when requested or when feature messaging changed)

Respect Apple App Store character limits:
- `name.txt`: ≤ 30
- `subtitle.txt`: ≤ 30
- `keywords.txt`: ≤ 100 (comma-separated, no unnecessary spaces)
- `promotional_text.txt`: ≤ 170
- `description.txt` / `release_notes.txt`: ≤ 4000

## 4. Conditional Screenshot Refresh

Only refresh screenshots when **visible core UI changed** (browse, search, reader, comments) or the user explicitly asks to update store screenshots:

1. Re-capture using `.local/app-store-capture` (iPhone + iPad) and `.local/app-store-capture-mac` (Mac) following [AppStoreAssets/README.md](../../../AppStoreAssets/README.md).
2. Validate dimensions, RGB sRGB no-alpha PNG format, and OCR safety checks (no personal account details, test ads, or disallowed terms).
3. Update `AppStoreAssets/CreativeAssets/Screenshots/` and stage for Fastlane:
   ```bash
   ./dev fastlane stage_screenshots
   ```
4. Set `include_screenshots=true` for release submission; otherwise leave `include_screenshots=false` to skip slow re-uploads.

## 5. Build & Upload to TestFlight (iOS + macOS)

Confirm the `scphub` app target version/build matches the release (`bump_version` if needed), then build, export, upload both `.ipa` and `.pkg`, and wait for Apple processing:

```bash
./dev fastlane upload_beta platforms:ios,macos wait:true
```

## 6. Submission Gate (Semi-Automatic by Default)

- **Default (semi-automatic)**: **STOP** here and report:
  - Target version & build number (iOS + macOS)
  - TestFlight processing status
  - Summary of changes, PR URLs, and QA/UI test results
  - Exact trilingual `release_notes.txt` (and any other metadata diffs)
  - Whether screenshots will be updated (`include_screenshots`)
  Wait for the user to confirm submission before running Step 7.
- **Full-auto override**: Proceed directly to Step 7 **only** if the user explicitly requested immediate submission (e.g. `"直接提审"`).

## 7. Submit Both Platforms for App Store Review

```bash
./dev fastlane submit_release \
  platforms:ios,macos \
  skip_build:true \
  include_screenshots:<true|false> \
  submit:true
```

## 8. Exceptions Requiring Human Action in App Store Connect

Stop and report if submission hits any Apple-side requirement that Fastlane cannot automate:
- New paid agreements/contracts pending signature
- First-time submission of a new In-App Purchase / subscription
- App Privacy nutrition label or age rating questionnaire changes
- App Review rejection replies / appeals

## 9. Post-Release Cleanup & Git Sync

1. Remove transient Fastlane staging artifacts (`scphub/fastlane/build`, `scphub/fastlane/screenshots-ios`, `scphub/fastlane/screenshots-macos`).
2. If `scphub/fastlane/metadata/` or `AppStoreAssets/` changed, land them via [scphub-git-sync](../scphub-git-sync/SKILL.md) and confirm `./dev check-clean` exits `0`.
