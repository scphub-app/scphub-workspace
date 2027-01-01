---
name: scphub-appstore-release
description: >-
  Manages SCPHub iOS + macOS App Store releases using Fastlane: syncs localized
  metadata (zh-Hans, en-US, ja), conditionally refreshes screenshots plus Product Page
  Header and Search Results creative assets, builds and uploads signed IPA/PKG
  binaries to TestFlight, and submits both platforms for App Store review with a
  semi-automatic confirmation gate unless explicitly told to submit directly.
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

## 4. Conditional Screenshot & Creative Assets Refresh

Routine releases default to `include_screenshots=false`, which also defaults `include_creative_assets=false` to skip slow re-uploads.

- **App screenshots** (36 PNGs: `iPhone`, `iPad`, `Mac` × `zh-Hans`, `en`, `ja` × `browse`, `search`, `read`, `comments`): refresh when **visible core UI changed** or the user explicitly asks to update store screenshots.
- **Product Page Header & Search Results creative assets** (6 PNGs: `Header-{zh-Hans,en,ja}-3840x1646.png` 21:9 + `SearchResults-{zh-Hans,en,ja}-1920x1280.png` 3:2): refresh when **brand visual direction, store positioning, or hero copy changed** or the user explicitly asks to update them.

Steps:

1. **App screenshots**: Re-capture using `.local/app-store-capture` (iPhone + iPad) and `.local/app-store-capture-mac` (Mac) following [AppStoreAssets/README.md](../../../AppStoreAssets/README.md). Validate dimensions, 8-bit RGB sRGB no-alpha PNG format, and OCR safety checks (no personal account details, test ads, or disallowed terms), then update `AppStoreAssets/CreativeAssets/Screenshots/`.
2. **Product Page Header & Search Results**: Regenerate/export under `AppStoreAssets/CreativeAssets/` following [AppStoreAssets/README.md](../../../AppStoreAssets/README.md):
   - Keep central brand and localized copy strictly inside Apple's official PSD safe areas: Header `(1097, 493)–(2743, 1154)` at `3840×1646`; Search Results `(418, 382.5)–(1502, 897.5)` at `1920×1280` (3:2 within `1920×1280`–`3840×2560`).
   - Export as 8-bit RGB, sRGB, no-alpha PNGs (no `tRNS` chunk, ≤ 500 MiB / 524,288,000 bytes) and refresh `AppStoreAssets/CreativeAssets/validation.json` and `AppStoreAssets/CreativeAssets/Review/`.
3. **Stage and validate locally**:
   ```bash
   # Stage screenshots + creative assets (validates Header/SearchResults PNG specs)
   ./dev fastlane stage_screenshots

   # Or stage/validate creative assets only
   ./dev fastlane stage_creative_assets
   ```
4. **Release upload flags**:
   - `include_screenshots=true` automatically defaults `include_creative_assets=true`.
   - Pass `include_creative_assets:<true|false>` explicitly to toggle creative assets independently (e.g. `include_screenshots:false include_creative_assets:true` to update only Header/Search Results, or `include_screenshots:true include_creative_assets:false` to update only screenshots).
   - Fastlane uploads creative assets via `deliver`'s native `creative_assets` (`PRODUCT_PAGE_HEADER_ASSET` and `APP_STORE_SEARCH_RESULTS_ASSET`, placement group `DEFAULT_PROFILE`, `overwrite_creative_assets: true`), targeting **iOS/iPadOS (`ios`)** by default (`creative_assets_platforms:ios`, overrideable if needed; override groups via `ASC_HEADER_PLACEMENT_GROUP` / `ASC_SEARCH_PLACEMENT_GROUP`).
   - **Requirements & caveats**:
     - Requires Fastlane `>= 2.243.1` with `deliver` `creative_assets` support.
     - Creative assets require an **editable App Store version** (`PREPARE_FOR_SUBMISSION`, `DEVELOPER_REJECTED`, `REJECTED`, `METADATA_REJECTED`, or `INVALID_BINARY`). When calling `upload_metadata` standalone without an existing editable version, pass `version:<X.Y.Z>`.
     - Apple replaces placements via non-atomic delete/create: if a placement step fails mid-run, inspect App Store Connect's current placements and exact image IDs before retrying.
     - Fastlane's local HTML preview omits creative assets — verify Header and Search Results appearance in App Store Connect's Preview tool before final submission.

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
  - Whether Product Page Header & Search Results creative assets will be updated (`include_creative_assets`, defaulting to `include_screenshots`, target `creative_assets_platforms:ios`)
  Wait for the user to confirm submission before running Step 7.
- **Full-auto override**: Proceed directly to Step 7 **only** if the user explicitly requested immediate submission (e.g. `"直接提审"`).

## 7. Submit Both Platforms for App Store Review

```bash
./dev fastlane submit_release \
  platforms:ios,macos \
  skip_build:true \
  include_screenshots:<true|false> \
  include_creative_assets:<true|false> \
  submit:true
```
(Omit `include_creative_assets` to let it follow `include_screenshots`. Creative assets default to `creative_assets_platforms:ios`.)

## 8. Exceptions Requiring Human Action in App Store Connect

Stop and report if submission hits any Apple-side requirement that Fastlane cannot automate:
- New paid agreements/contracts pending signature
- First-time submission of a new In-App Purchase / subscription
- App Privacy nutrition label or age rating questionnaire changes
- App Review rejection replies / appeals

## 9. Post-Release Cleanup & Git Sync

1. Remove transient Fastlane staging artifacts (`scphub/fastlane/build`, `scphub/fastlane/screenshots-ios`, `scphub/fastlane/screenshots-macos`, `scphub/fastlane/creative-assets`).
2. If `scphub/fastlane/metadata/` or `AppStoreAssets/` changed, land them via [scphub-git-sync](../scphub-git-sync/SKILL.md) and confirm `./dev check-clean` exits `0`.
