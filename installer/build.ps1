# build.ps1 - compile Far_XIII.iss -> out\Far_XIII-setup.exe
# -Version x.y.z stamps the installer (passed to ISCC as /DAPPVER).
param([string]$Version = '')
$ErrorActionPreference = 'Stop'
$iscc = "$env:LOCALAPPDATA\Programs\Inno Setup 7\ISCC.exe"
if (-not (Test-Path $iscc)) {
    $candidates = @(
        "${env:ProgramFiles(x86)}\Inno Setup 7\ISCC.exe",
        "$env:ProgramFiles\Inno Setup 7\ISCC.exe",
        "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
    )
    $iscc = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if (-not $iscc) { throw "ISCC.exe not found - install Inno Setup" }
$argsList = @()
if ($Version) { $argsList += "/DAPPVER=$Version" }
$argsList += "$PSScriptRoot\Far_XIII.iss"
& $iscc @argsList
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
