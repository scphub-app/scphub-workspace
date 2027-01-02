# SCPHub Workspace Agent Rules

Always open `/Users/swift/Desktop/scphub-workspace.nosync` as the workspace root so `.agents/skills/` and `.agents/skills.json` are automatically discovered across all submodules.

## Mandatory Workflow Routing

1. **Any feature, bug fix, or code change in `scphub/`, `scphub-backend/`, or `tools/`**:
   - Follow [scphub-implement-and-cr](.agents/skills/scphub-implement-and-cr/SKILL.md): follow `scphub/AGENTS.md` conventions and run a mandatory independent read-only subagent CR (zero Blocker/Major findings remaining).
   - Follow [scphub-qa-and-ui-test](.agents/skills/scphub-qa-and-ui-test/SKILL.md): verify iOS + macOS builds, `./dev test`, `./dev ui-test`, and visual screenshot checks.
   - Follow [scphub-git-sync](.agents/skills/scphub-git-sync/SKILL.md): land modified private submodules via PR + squash auto-merge FIRST, then update root `scphub-workspace` gitlinks via PR + squash auto-merge SECOND, wait for `integration-gate` CI, and finish with `./dev check-clean` exiting `0`.

2. **Any App Store / TestFlight release, version bump, or store metadata/screenshot update**:
   - Follow [scphub-ship](.agents/skills/scphub-ship/SKILL.md) (orchestrating all 4 skills including [scphub-appstore-release](.agents/skills/scphub-appstore-release/SKILL.md)).
   - Build and submit **iOS + macOS** simultaneously (`platforms:ios,macos`).
   - Proactively evaluate and refresh/upload App Store screenshots plus Product Page Header and Search Results creative assets (`include_screenshots:true`, `include_creative_assets:true`) whenever visible UI, brand visuals, store copy, or un-uploaded `AppStoreAssets/CreativeAssets/` assets exist.
   - **Semi-automatic confirmation gate by default**: stop after TestFlight upload and present the release summary; only submit directly without asking when the user explicitly says `"直接提审"`.

3. **Document extension packs (`packs/{packId}`)**:
   - Follow [publish-document-extension-pack](skills/publish-document-extension-pack/SKILL.md) and keep them strictly separate from the core `.scppack` pipeline.

4. **Core site packs & Cloudflare Workers (`tools/`, `scphub-backend/`)**:
   - Respect the mandatory manual production confirmation gates documented in [README.md](README.md).
   - Proactively run `npm run deploy:pack` whenever `pack-server` runtime Worker code changes (skip it when only local CLI scripts or tests changed).

## Repository Hygiene & Safety

- `scphub-workspace` is a **public** repository. Never commit credentials, `.p8` keys, `.local/`, `GoogleService-Info.plist`, or any path rejected by `scripts/check-root-hygiene.sh`.
- Always leave every local git worktree clean on `main` and synced with `origin/main` (`./dev check-clean`).
- **Regional Connectivity & Remote Config Defaults**: Users in mainland China (~79% of MAU) may be unable to reach Firebase Remote Config. Every Remote Config key must carry a functional built-in default in `LocalConfig` / `defaultRemoteConfig` and never block core functionality when unreachable (treat Remote Config strictly as optional overrides or emergency kill switches).
