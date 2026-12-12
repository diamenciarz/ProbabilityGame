# Versioning and updates

The Windows build updates itself from GitHub Releases. This page describes how builds get a version, how they are published, and how the game finds and installs a newer one.

## Build version

- Every CI build has a version **`<build>+<short sha>`**, for example `142+3fa9c1d`. `<build>` is the CI workflow's run number, which only goes up; `<short sha>` is the first 7 characters of the commit.
- CI writes it into `application/config/version` in its own copy of `project.godot` just before the Windows export. The committed `project.godot` has no version.
- `BuildVersion` (`ui/update/build_version.gd`) reads it. Builds made outside CI (the editor, a local export) have no version and count as **build 0**.
- The version is shown in the title screen corner ("Build 142+3fa9c1d · Godot 4.8...", or "Build dev" without one) and at the top of **Settings > Updates**.
- Builds are compared by build number only, as integers: 142 is newer than 99.

## Publishing

On every push to `main` the CI **Windows export** job:

1. stamps the version and exports `BellAndBrine.exe`;
2. uploads it as the **BellAndBrine-windows** artifact (pull requests stop here);
3. writes `BellAndBrine.exe.sha256` (`sha256sum` output) and creates the release **`build-<build>`** in the public repository [diamenciarz/BellAndBrine-releases](https://github.com/diamenciarz/BellAndBrine-releases) with both files, marked as latest.

Publishing uses the repository secret `RELEASES_TOKEN`, a token that can create releases in the releases repository. If the secret is missing, the step prints a notice and the build still passes. A re-run of a run that already published skips publishing. The releases repository needs at least one commit (for example a README) so the release tags have a branch to point at.

The token is only ever in CI. The game reads releases without any token.

## Checking for updates

- **When:** once after the title screen opens (if **Settings > Updates > Check for updates when the game starts** is on, the default), and whenever the player presses **Check for updates** in **Settings > Updates**.
- **Where:** `https://api.github.com/repos/diamenciarz/BellAndBrine-releases/releases/latest`, read without authentication. To use another source, set `release_url` in the `[updates]` section of `user://settings.cfg`; empty means the default.
- **What:** the release's tag gives its build number. A release counts only if it has both `BellAndBrine.exe` and `BellAndBrine.exe.sha256`. If its build is newer than the running one, a dialog offers **Update** or **Later**. Build 0 never updates.
- **Failures:** no network, a GitHub error or a malformed release do nothing at launch. A manual check shows "Could not check for updates." under the button.
- **Never runs** in the editor, headless (tests, CI), under `--autoplay`, or on anything but an exported Windows build (`UpdateFlow.allowed()`). In those cases the button shows "Updates only work in the Windows build."

## Installing an update

Pressing **Update** does the following, next to the running exe:

1. Read the expected SHA-256 from the `.sha256` asset.
2. Download the exe to `BellAndBrine.exe.new`.
3. Check its size against the release asset size and its SHA-256 against step 1.
4. Rename the running `BellAndBrine.exe` to `BellAndBrine.exe.old` (Windows allows renaming a running exe), then rename `.new` to `BellAndBrine.exe`.
5. Start the new exe with `OS.create_process` and quit.

The next start deletes `BellAndBrine.exe.old` (again after 5 s if the old process still held it).

If any step fails, the original exe is put back (or never moved), `.new` is deleted, the current build keeps running and a dialog says what went wrong. This includes a failed relaunch in step 5: the new exe is removed and `.old` is renamed back.

The game must sit in a folder the player can write to (not `Program Files`), since the exe is replaced in place.

## Code

| File | Role |
|---|---|
| `ui/update/build_version.gd` | `BuildVersion`: current version, build numbers from versions and tags, comparison. |
| `ui/update/release_info.gd` | `ReleaseInfo`: parses the release JSON and the `.sha256` text. |
| `ui/update/release_source.gd` | `ReleaseSource`: where releases come from (latest release, a text file, a download). Coroutines; failures return empty values. |
| `ui/update/github_release_source.gd` | `GitHubReleaseSource`: the real source, using `HTTPRequest` and following redirects. |
| `ui/update/updater.gd` | `Updater`: check, download, verify, swap, rollback, relaunch and cleanup. No UI; the source, exe path and version are injected. |
| `ui/update/update_flow.gd` | `UpdateFlow`: the Node `MenuApp` owns; launch check, Settings button, Update / Later and progress dialogs. |

`tests/unit/test_updater.gd` runs the `Updater` headless with a fake source on temp files in `user://`: version comparison, a full swap, a wrong checksum, a wrong size, a failed download, a failed move into place, a failed relaunch, and the Settings button doing nothing headless.
