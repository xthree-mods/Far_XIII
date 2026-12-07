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

Far Manager 3 uses `-import` and `-export` command-line switches. The installer exports a full `.farconfig` backup into `%LOCALAPPDATA%\Far XIII\backups` before importing the XIII colors.
