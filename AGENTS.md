# Project notes

Build the installer:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File installer/build.ps1 -Version 0.1.0
```

Output: `installer/out/Far_XIII-setup.exe` (ignored by git).

Useful silent-install parameters for testing:

```text
/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /FARDIR=C:\Path\To\Far /DIR=C:\Path\To\TestApp /LOG=C:\Path\setup.log
```

`/ALLOWRUNNINGFAR` bypasses the running-Far safety check and should only be used in controlled tests.

Far Manager 3 uses `-import` and `-export` command-line switches. The installer exports a full `.farconfig` backup into `%LOCALAPPDATA%\Far XIII\backups` before importing the XIII options/colors. The colors component also imports `assets/far/[XIII]_options.farconfig`, which sets `Interface.VirtualTerminalRendering=1` and `Interface.SetPalette=0`.

Windows Terminal notes:

- JSON fragments can only contribute profiles and color schemes. Global settings such as `defaultProfile`, `launchMode`, `copyOnSelect`, warning behavior, and keybindings are merged by `assets/wt/Update-WTSettings.ps1` directly into every existing stable/preview/canary/unpackaged `settings.json` found under `%LOCALAPPDATA%`.
- Before rewriting a settings file, the script creates `settings.json.bak-yyyyMMdd-HHmmss` next to it. PowerShell 5.1 cannot preserve JSONC comments when rewriting JSON, so the backup is the authoritative pre-install copy.
- If SF Mono is registered in HKCU/HKLM Fonts (or matching `SFMono*` files exist in user/system font directories), the script also writes `profiles.defaults` with background `#162130`, color scheme `Dimidium`, and font `SF Mono` size 11. Otherwise it leaves `profiles.defaults` unchanged; the fragment itself uses the fallback face list `SF Mono, Cascadia Mono`.
- For controlled end-to-end tests, run the installer with `APPDATA` and `LOCALAPPDATA` pointed at temporary Windows-style paths. The WT scripts honor those environment variables. In Git Bash, prefix the setup command with `MSYS2_ARG_CONV_EXCL='*'` so Inno switches such as `/VERYSILENT` are not rewritten to Git paths.
- The optional `plugins` component copies `assets/far/plugins` recursively into `<selected Far folder>\Plugins`. The bundled plugin DLLs are x64; use them only with x64 Far Manager. Setup checks that the destination is writable and blocks installation while Far is running because plugin DLLs may be locked. Uninstall removes only the plugin files installed by setup.
- Releases are built by `.github/workflows/release.yml` when a tag beginning with `v` is pushed. Numeric forms such as `v1.0` and `v1.0.0` are accepted. The workflow can also be manually dispatched for an existing tag. It installs Inno Setup 7.1.1 with winget, strips the leading `v` for `APPVER`, builds `installer/out/Far_XIII-setup.exe`, and attaches it to the GitHub Release using `gh`.
