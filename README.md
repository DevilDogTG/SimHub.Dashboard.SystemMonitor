# SimHub Dashboard: System Monitor

A 1280x720 SimHub dashboard showing CPU, GPU, RAM, VRAM and FPS, with history graphs of load (CPU and GPU), disk
activity (one line per drive, up to four) and network traffic (download above the zero line, upload below).

## Requirements

- HWiNFO64 with Shared Memory Support enabled
- The [DevDogs System Info](https://github.com/DevilDogTG/SimHub.Plugins.SystemInfo) SimHub plugin, 1.2.0 or later for the
  disk and network graphs (`DDSystemInfoPlugin.*` properties).
  Every binding uses its hardware-agnostic names, so the dashboard works on any PC the plugin supports. Values show `-`
  while HWiNFO isn't running.

## Layout

| Path | What it is |
|---|---|
| `src/System Monitor/` | The dashboard folder exactly as SimHub stores it in `DashTemplates` |
| `scripts/Import-FromSimHub.ps1` | Copies SimHub's installed `DashTemplates\System Monitor` into `src/System Monitor/` after a Dash Studio edit |

`.simhubdash` exports are not tracked; they are attached to GitHub releases.

## Installing and editing

SimHub gets this dashboard from its GitHub releases through the DevDogs System Info plugin (**Additional plugins >
DevDogs System Info**, UPDATES), on every PC, the maintainer's included. Test builds are GitHub pre-releases: set
*Update channel* to **Pre-release** to be offered them.

Don't link `DashTemplates\System Monitor` to this repo with a junction: the plugin does not update a linked folder.

To change the dashboard in Dash Studio:

1. Install the version you are changing from the plugin page (the latest release or pre-release).
2. Edit and save in Dash Studio. SimHub saves into its `DashTemplates\System Monitor` folder.
3. Copy that folder into the repo:

   ```powershell
   .\scripts\Import-FromSimHub.ps1
   ```

   It copies every file except SimHub's `_Backups/`, removes repo files SimHub's copy no longer has (listing each), and
   refuses to overwrite uncommitted changes under `src/` unless you pass `-Force`.
4. Review `git diff` and commit. A Dash Studio save also regenerates the dashboard `Id`.

Changes made in the repo itself (scripted `.djson` edits) reach SimHub through a pre-release.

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

### Pre-releases

A test build is published the same way from the feature branch, before the PR merges, as a GitHub pre-release:
`DashboardVersion` is `X.Y.Z-dev.N` (both files), the tag `vX.Y.Z-dev.N`, the asset
`System.Monitor.vX.Y.Z-dev.N.simhubdash`, and `gh release create` gets `--prerelease`. GitHub's latest release skips
pre-releases, so only the plugin's Pre-release channel offers them. The PR that merges sets the plain `X.Y.Z`.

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
