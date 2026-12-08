# Far XIII Mod

A configurator for an existing **Far Manager 3 x64** installation. It installs XIII config with custom color scheme, adds a Windows Terminal profile, applies opinionated Windows Terminal defaults, and copies a set of x64 Far plugins.

**Far Manager 3 x64** itself is not bundled (redistribution is not permitted). The installer only configures an existing installed or portable copy.

## Features

- automatically detects `Far.exe` or lets the user select its folder;
- supports installed and portable copies of Far Manager 3;
- exports a backup of the current Far configuration before importing colors;
- imports `[XIII]_colors.farconfig` and `[XIII]_options.farconfig`;
- enables Far's Virtual Terminal renderer and disables the classic palette override;
- adds a Far Manager profile to Windows Terminal through a JSON Fragment;
- optionally sets the Far profile as the Windows Terminal `defaultProfile`;
- configures Windows Terminal startup, clipboard, warning, and keybinding behavior;
- copies bundled x64 plugins into `Far\Plugins`.

SF Mono is **not** distributed with the installer. The Windows Terminal profile uses the fallback font list `SF Mono, Cascadia Mono`: SF Mono is used when it is already installed, otherwise Windows Terminal falls back to Cascadia Mono.

## Requirements

- Windows 10 or newer;
- Far Manager 3 x64, installed or portable — get it at https://www.farmanager.com/download.php
- Windows Terminal if the terminal profile/settings components are selected;
- Inno Setup 7, only when building the installer from source.

## Installation

1. Close all running Far Manager windows.
2. Run `Far_XIII-setup.exe`.
3. Select the desired components:
   - Windows Terminal profile;
   - Windows Terminal settings;
   - XIII color scheme and required Far options;
   - bundled plugins.
4. Confirm or select the folder containing `Far.exe`.

If Far Manager is installed in `Program Files`, copying plugins may require elevated permissions. A portable copy in a user-writable folder normally does not require elevation.

### Silent installation

```cmd
Far_XIII-setup.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /FARDIR="C:\Path\To\Far" /COMPONENTS="wt,wtsettings,colors,plugins"
```

Optional parameters:

```cmd
/DIR="C:\Path\To\FarXIII" /LOG="C:\Path\setup.log"
```

`/ALLOWRUNNINGFAR` bypasses the running-Far safety check and should only be used in controlled tests. A running Far instance can overwrite the imported settings when it exits or keep plugin DLLs locked.

## Far configuration changes

The colors component imports a small `[XIII]_options.farconfig` fragment before the XIII palette:

- `Interface.VirtualTerminalRendering = 1` — enables **Options → Interface settings → Use Virtual Terminal for rendering**;
- `Interface.SetPalette = 0` — disables **Options → Colors → Classic palette**, allowing the terminal color scheme to provide the palette.

The installer exports the previous Far configuration to `%LOCALAPPDATA%\Far XIII\backups` before importing these files.

## Windows Terminal changes

The profile is installed as a JSON Fragment:

```text
%LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\FarXIII\far_profile.json
```

JSON Fragments cannot change global Windows Terminal settings. The `wtsettings` component therefore edits existing stable/preview/canary/unpackaged `settings.json` files directly:

- `defaultProfile` — Far Manager;
- `launchMode` — `maximized`;
- `copyOnSelect` — `true`;
- `warning.confirmCloseAllTabs` — `false`;
- `warning.multiLinePaste` — `never`;
- copy/paste/duplicate-pane/fullscreen keybindings.

Before writing each file, the installer creates a backup next to it:

```text
settings.json.bak-yyyyMMdd-HHmmss
```

PowerShell 5.1 cannot preserve JSONC comments when rewriting JSON, so the backup is the authoritative pre-installation copy.

When SF Mono is installed, `profiles.defaults` is additionally configured with:

- `background: #162130`;
- `colorScheme: Dimidium`;
- `font.face: SF Mono`;
- `font.size: 11`.

## Bundled plugins

The bundled plugins are copied recursively to:

```text
<selected Far folder>\Plugins
```

Only x64 builds are currently included:

| Plugin | License | Corresponding source / upstream |
|---|---|---|
| AdvCmpEx | BSD 3-Clause | https://github.com/FarPlugins/AdvCmpEx |
| VisRen | BSD 3-Clause | https://github.com/FarPlugins/VisRen |
| FileCopyEx3 | GPL-3.0-or-later | https://github.com/michaellukashov/filecopyex3 |
| TorrentInfo | GPL-3.0-or-later | https://svn.code.sf.net/p/farplugs/code/TorrentInfo/ |

The plugins remain under their own licenses. The table above provides corresponding-source links for the GPL components. Copies of these notices and the complete GPL-3.0 license text are stored in `assets/far/plugins` and copied together with the plugins during installation.

## Uninstallation

The uninstaller removes:

- files installed by Far XIII itself;
- bundled plugin files installed by the installer;
- the `FarXIII` Windows Terminal fragment.

The uninstaller intentionally does not remove or roll back:

- the imported Far color scheme and Far interface options;
- backup files;
- global Windows Terminal `settings.json` changes.

## Releases

GitHub Actions builds the installer for pushed numeric version tags starting with `v` and attaches `Far_XIII-setup.exe` to the corresponding GitHub Release. Both short and full numeric versions are accepted, for example `v1.0` or `v1.0.0`.

To publish a release, tag a commit and push the tag:

```bash
git tag v0.1.0
git push origin v0.1.0
```

The workflow can also be run manually from the GitHub Actions tab for an existing tag using the `workflow_dispatch` input.

## Building locally

Install Inno Setup 7 once, for example with winget:

```powershell
winget install --id JRSoftware.InnoSetup.7 --exact --version 7.1.1
```

Alternatively, download it from the official Inno Setup downloads page: https://jrsoftware.org/inno-setup/downloads

Then clone and build:

```powershell
git clone https://github.com/xthree-mods/Far_XIII.git
cd Far_XIII
powershell -NoProfile -ExecutionPolicy Bypass -File installer/build.ps1 -Version 0.1.0
```

Output:

```text
installer/out/Far_XIII-setup.exe
```

The `installer/out` directory is ignored by git.

## Repository layout

```text
assets/
  far/
    [XIII]_colors.farconfig
    [XIII]_options.farconfig
    plugins/          # bundled x64 third-party plugins
  wt/
    Install-WTFragment.ps1
    Update-WTSettings.ps1
installer/
  Far_XIII.iss
  build.ps1
.github/
  workflows/
    release.yml
```

## License

The original installer scripts, PowerShell helpers, and XIII configuration are distributed under **GPL-3.0-or-later**. See [LICENSE](LICENSE).

Third-party plugins in `assets/far/plugins` are distributed under their own licenses, as shown above and/or in the files accompanying each plugin. Far Manager and Windows Terminal are separate products with their own licenses.
