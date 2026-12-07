[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$FarExe,

    [ValidateNotNullOrEmpty()]
    [string]$FragmentAppName = 'FarXIII',

    [ValidateNotNullOrEmpty()]
    [string]$ProfileName = 'Far Manager'
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $FarExe -PathType Leaf)) {
    throw "Far.exe not found: $FarExe"
}

$targetDir = Join-Path $env:LOCALAPPDATA "Microsoft\Windows Terminal\Fragments\$FragmentAppName"
$targetFile = Join-Path $targetDir 'far_profile.json'
New-Item -ItemType Directory -Force -Path $targetDir | Out-Null

$fragment = [ordered]@{
    profiles = @(
        [ordered]@{
            guid              = '{1336c165-ceab-5658-91c7-0e0cbe4d94f7}'
            name              = $ProfileName
            commandline       = '"' + $FarExe + '"'
            icon              = $FarExe
            startingDirectory = '%USERPROFILE%'
            scrollbarState    = 'hidden'
            padding           = '0'
            background        = '#162130'
            font              = [ordered]@{
                face             = 'SF Mono, Cascadia Mono'
                size             = 11
                antialiasingMode = 'grayscale'
            }
        }
    )
}

$json = $fragment | ConvertTo-Json -Depth 8
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($targetFile, $json, $utf8NoBom)
Write-Output $targetFile
