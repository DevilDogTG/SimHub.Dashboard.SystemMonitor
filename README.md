# SimHub Dashboard: System Monitor

A 1280x720 SimHub dashboard showing CPU, GPU, RAM, VRAM and FPS.

## Requirements

- HWiNFO64 with Shared Memory Support enabled
- The [DevDogs System Info](https://github.com/DevilDogTG/SimHub.Plugins.SystemInfo) SimHub plugin (`DDSystemInfoPlugin.*` properties).
  Every binding uses its hardware-agnostic names, so the dashboard works on any PC the plugin supports. Values show `-`
  while HWiNFO isn't running.

## Layout

| Path | What it is |
|---|---|
| `src/System Monitor/` | The dashboard folder exactly as SimHub stores it in `DashTemplates` |
| `scripts/Install-SimHubLink.ps1` | Links SimHub's `DashTemplates\System Monitor` to `src/System Monitor/` |

`.simhubdash` exports are not tracked; they are attached to GitHub releases.

## Editing with SimHub

SimHub's Dash Studio saves into `DashTemplates`. A directory junction there makes it save straight into this repo.

1. Close SimHub.
2. From an elevated PowerShell in the repo root:

   ```powershell
   .\scripts\Install-SimHubLink.ps1
   ```

   SimHub's existing copy is moved to `$HOME\SimHub-DashBackups\`, not deleted.
3. Start SimHub and edit as usual, then commit from the repo.

The junction means SimHub always shows the branch that is checked out. Close the dashboard in Dash Studio before switching branches.

Don't import a `.simhubdash` of the same name while linked: SimHub would overwrite the folder, and that folder is now this repo.

## Readable diffs

`System Monitor.djson` is a single minified JSON line. Register the pretty-print diff driver once per clone:

```powershell
git config diff.djson.textconv "PYTHONUTF8=1 python -m json.tool --no-ensure-ascii"
```

## Releasing

Every PR that bumps `DashboardVersion` is released once it merges. PRs without a bump are not released.

`DashboardVersion` (set in Dash Studio's dashboard properties) is `X.Y.Z`, bumped in the PR that makes the change:

| Bump | When |
|---|---|
| X | A deliberate major release, decided by the maintainer |
| Y (Z resets to 0) | A new feature, or a dependency update: SimHub, the DevDogs System Info plugin, or another plugin |
| Z | A fix to something that already exists |
| None | Hidden layers, refactors with no visible change, repo tooling |

A `.simhubdash` is a zip of the `System Monitor/` folder, so build it from the merged commit rather than exporting it
from Dash Studio. It then holds exactly the files tracked under `src/` (SimHub's `_Backups/` is git-ignored):

```powershell
git archive --format=zip -9 -o "System.Monitor.v<version>.simhubdash" <commit>:src
```

Tag that commit and publish the release with the file attached:

```powershell
git tag -a v<version> <commit> -m "release: v<version>"
git push origin v<version>
gh release create v<version> --title "v<version>" --notes-file <notes.md> --verify-tag "System.Monitor.v<version>.simhubdash"
```

The release notes state the SimHub version the dashboard was saved with and the minimum DevDogs System Info plugin version.

### Install contract

The DevDogs System Info plugin installs and updates this dashboard from these releases: it reads
`releases/latest` (Stable channel) or `releases?per_page=30` (Pre-release channel), downloads the asset and checks
its size and GitHub's `sha256:` digest. It refuses any release that breaks one of these rules, so every release
must keep them:

- The tag is `vX.Y.Z`, or `vX.Y.Z-dev.N` for a pre-release, which is marked as a pre-release on GitHub. Releases
  are never drafts. A tag is never moved or reused: fix a bad release with a new version.
- The release has exactly one asset, named `System.Monitor.vX.Y.Z.simhubdash` with the tag's version, at most 20 MB.
- Every zip entry is under `System Monitor/` with a plain relative path, and there are at most 2,000 files. The zip
  contains `System Monitor/System Monitor.djson` and `System Monitor/System Monitor.djson.metadata`.
- `DashboardVersion` in `System Monitor.djson.metadata` equals the tag's version exactly, including any `-dev.N`.
  Keep the copy in the `.djson` `Metadata` block the same.

Building with `git archive` as above meets the zip rules. Before publishing, check the version inside the built file
(Windows' own `tar` reads zips; Git's `tar`, which may come first on `PATH`, does not):

```powershell
& "$env:SystemRoot\System32\tar.exe" -xOf "System.Monitor.v<version>.simhubdash" "System Monitor/System Monitor.djson.metadata" | Select-String DashboardVersion
```
