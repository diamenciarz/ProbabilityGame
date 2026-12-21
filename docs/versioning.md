# Versioning and updates

The Windows build updates itself from GitHub Releases on [diamenciarz/ProbabilityGame](https://github.com/diamenciarz/ProbabilityGame/releases). This page describes how builds get a version, how they are published, and how the game finds and installs a newer one.

## Build version

- Every CI build has a version **`0.1.<build>+<short sha>`**, for example `0.1.142+3fa9c1d`. `<build>` is the CI workflow's run number; `<short sha>` is the first 7 characters of the commit.
- CI writes it into `application/config/version` in its own copy of `project.godot` just before the Windows export. The committed `project.godot` has no version.
- `BuildVersion` (`ui/update/build_version.gd`) reads it. Builds made outside CI (the editor, a local export) have no version.
- The version is shown in the title screen corner ("Build 0.1.142+3fa9c1d · Godot 4.8...", or "Build dev" without one) and at the top of **Settings > Updates**.
- Versions are compared as semver. A leading `v` on a tag and `+` build metadata are ignored, so tag `v0.1.142` matches build `0.1.142+3fa9c1d`. Pre-releases sort before the matching final version (`1.2.3-rc.1` is older than `1.2.3`).

## Publishing

On every push to `main` the CI **Windows export** job:

1. stamps the version and exports `BellAndBrine.exe`;
2. uploads it as the **BellAndBrine-windows** artifact (pull requests stop here);
3. writes `BellAndBrine.exe.sha256` (`sha256sum` output) and creates the release **`v0.1.<build>`** on [diamenciarz/ProbabilityGame](https://github.com/diamenciarz/ProbabilityGame/releases) with both files, marked as latest.

Publishing uses the workflow `GITHUB_TOKEN` (`contents: write`). The token stays in CI. If publishing fails, the step prints a notice and the Windows export still passes. A re-run of a run that already published skips publishing.

The game reads releases without any token. No GitHub secret is stored in the repo or in the exported `.exe`.

## Checking for updates

- **When:** once after the title screen opens (if **Settings > Updates > Check for updates when the game starts** is on, the default), and whenever the player presses **Check for updates** in **Settings > Updates**. The check is asynchronous and never blocks the title screen.
- **Where:** `https://api.github.com/repos/diamenciarz/ProbabilityGame/releases/latest`, read without authentication. To use another source, set `release_url` in the `[updates]` section of `user://settings.cfg`; empty means the default.
- **What:** the release tag is the version. A release counts only if it is a published (not draft, not pre-release) release with a Windows `.exe` asset. The updater prefers an asset whose name matches the running exe, then `BellAndBrine.exe`, then another `.exe`. Size comes from the release JSON. SHA-256 comes from the asset `digest`, a `.sha256` sidecar, or both. If the tag is newer than the running build, the title corner shows "Update … available", Settings lists the notes, and a dialog offers **Update** or **Later**. A build without a version never updates.
- **Failures:** offline, timeout, HTTP error, rate-limit, a private or missing release (404), malformed JSON, or a missing asset do nothing at launch. A manual check shows a short status under the button, such as "Could not reach the update server." or "No published Windows release was found."
- **Never runs** in the editor, headless (tests, CI), under `--autoplay`, or on anything but an exported Windows build (`UpdateFlow.allowed()`). In those cases the button shows "Updates only work in the Windows build."

## Installing an update

Pressing **Update** (or **Install update and restart** in Settings) does the following:

1. Download the exe into `update_staging/` next to the running exe.
2. Check its size against the release asset size and, when a digest is available, its SHA-256.
3. Write `update_staging/apply_update.bat`, a helper that waits for this process to exit (Windows locks the running exe), renames the current exe to `<exe>.old`, moves the staged file into place, starts the new exe, and puts `.old` back if the swap fails.
4. Start the helper with `cmd.exe` and quit.

The next start deletes leftover staging files and `<exe>.old` (again after 5 s if the old process still held them).

If any step before quit fails, the running exe is unchanged, the staged file is deleted, and a dialog says what went wrong.

The game must sit in a folder the player can write to (not `Program Files`), since the exe is replaced in place.

## Code

| File | Role |
|---|---|
| `ui/update/build_version.gd` | `BuildVersion`: current version, semver parse and comparison. |
| `ui/update/release_info.gd` | `ReleaseInfo`: parses the release JSON, picks the Windows asset, reads SHA-256. |
| `ui/update/release_source.gd` | `ReleaseSource`: where releases come from (latest release, a text file, a download). Coroutines; failures return empty values. |
| `ui/update/github_release_source.gd` | `GitHubReleaseSource`: the real source, using `HTTPRequest` and following redirects. Maps timeout, offline, 404, rate-limit and malformed JSON to status text. |
| `ui/update/swap_helper.gd` | `SwapHelper`: staging paths and the Windows swap-and-relaunch script. |
| `ui/update/updater.gd` | `Updater`: check, download, verify, stage, write the helper, apply and rollback. No UI; the source, exe path and version are injected. |
| `ui/update/update_flow.gd` | `UpdateFlow`: the Node `MenuApp` owns; launch check, Settings button, title status, Update / Later and progress dialogs. |

`tests/unit/test_updater.gd` runs headless with a fake source on temp files in `user://`: semver comparison, release JSON parsing, asset selection, offline and HTTP error mapping, staging paths, swap-script generation, a full stage-and-swap, a wrong checksum, a wrong size, a failed download, a failed move into place, a failed helper launch, and the Settings button doing nothing headless.
