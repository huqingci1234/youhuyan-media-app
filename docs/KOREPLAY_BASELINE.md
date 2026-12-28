# Koreplay-based Youhuyan Player development

## Integration baseline

- Target repository: `huqingci1234/youhuyan-player`
- Development branch: `koreplay-tv-development`
- Upstream: `https://github.com/ingriddaleusag-dotcom/Koreplay`
- Pinned upstream revision: `a0ede2ea7ae5e1643cb1164bb2f009a72f474f25`
- Upstream license: GNU AGPL-3.0; retain `LICENSE`, `NOTICE`, upstream copyright notices, and third-party notices. Any distributed modified build must provide the corresponding complete source and modifications under the applicable license terms.

## Verified upstream capabilities

The upstream README and source tree identify:
- Kotlin + Jetpack Compose Android application.
- TVBox configuration compatibility.
- Optional Java, QuickJS, Python, and Node.js execution environments.
- Media3 / ExoPlayer and IJK playback modules.
- A modular host/plugin architecture and a separate plugin SDK.

## Confirmed gap before TV release

The inspected upstream mobile manifest declares the regular Android `LAUNCHER` category. It does not currently declare `android.software.leanback` or a `LEANBACK_LAUNCHER` entry. The upstream project describes itself as a phone/tablet app. Therefore, TV support is a development task, not an existing verified feature.

## Product requirements for this integration

1. Preserve Android phone compatibility while adding a dedicated Android TV / TV-box experience.
2. Add a TV launcher entry and TV device declarations without breaking mobile installation.
3. Implement TV-first navigation: D-pad focus visibility, predictable focus restoration, large readable typography, safe focus traversal, and remote Back/Enter handling.
4. Validate TVBox source/config parsing and playback on real TV-box devices.
5. Validate local Python and JavaScript source import/execution, including the actual runtime/plugin dependencies.
6. Keep the existing repository's other projects and branches untouched. Work only on this development branch until the new build is verified.

## First CI milestone

`.github/workflows/koreplay-tv-baseline.yml` checks out the pinned upstream source and attempts the upstream universal debug build. This is a reproducible baseline check only. Branding, application ID, TV UI, TV launcher metadata, and project-specific modifications must be implemented and tested in subsequent commits.


## Linux CI build note

The CI workflow explicitly passes the runner's Python 3.10 executable through `-PpythonExe` so the upstream Windows-only local path does not break Linux builds.

## Upstream update safety gate

1. Scheduled checks build the upstream candidate in an isolated upstream/Koreplay checkout. They do not merge upstream code into main or overwrite the integration branch.
2. A failed dependency preparation, Gradle build, APK archive check, or applicationId check stops the workflow before Release publication. Previous Releases remain untouched.
3. Candidate APKs are published only as GitHub prereleases with the exact upstream commit SHA in the tag and release notes. Repeated upstream commits are not published twice.
4. A prerelease is not a stable/user-facing update. Stable release requires a separately reviewed build after Youhuyan branding, TV launcher/focus behavior, source/config import, playback, and regression tests pass.
5. If a future upstream merge conflicts with Youhuyan patches, keep the last known-good project revision; resolve and test on a candidate branch before promotion. Never force-push or replace the stable branch as part of scheduled sync.
6. The in-app updater must query only the stable Youhuyan release channel by default, never prerelease builds.

The CI currently validates the upstream baseline package identity (com.koreplay.mobile). This is not the final Youhuyan application ID and must be replaced only after the product package ID is explicitly finalized.
