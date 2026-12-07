[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()]
    [string]$ProfileGuid = '{1336c165-ceab-5658-91c7-0e0cbe4d94f7}',

    [string]$SettingsPath = ''
)

$ErrorActionPreference = 'Stop'

function Remove-JsonComments {
    param([string]$Text)

    $sb = New-Object System.Text.StringBuilder
    $inString = $false
    $escaped = $false
    $inLineComment = $false
    $inBlockComment = $false

    for ($i = 0; $i -lt $Text.Length; $i++) {
        $c = $Text[$i]
        $n = [char]0
        if ($i + 1 -lt $Text.Length) { $n = $Text[$i + 1] }

        if ($inString) {
            [void]$sb.Append($c)
            if ($escaped) {
                $escaped = $false
            } elseif ($c -eq '\') {
                $escaped = $true
            } elseif ($c -eq '"') {
                $inString = $false
            }
            continue
        }

        if ($inLineComment) {
            if ($c -eq "`r" -or $c -eq "`n") {
                $inLineComment = $false
                [void]$sb.Append($c)
            }
            continue
        }

        if ($inBlockComment) {
            if ($c -eq '*' -and $n -eq '/') {
                $inBlockComment = $false
                $i++
            }
            continue
        }

        if ($c -eq '"') {
            $inString = $true
            [void]$sb.Append($c)
            continue
        }

        if ($c -eq '/' -and $n -eq '/') {
            $inLineComment = $true
            $i++
            continue
        }

        if ($c -eq '/' -and $n -eq '*') {
            $inBlockComment = $true
            $i++
            continue
        }

        [void]$sb.Append($c)
    }

    return $sb.ToString()
}

function Remove-JsonTrailingCommas {
    param([string]$Text)

    $sb = New-Object System.Text.StringBuilder
    $inString = $false
    $escaped = $false

    for ($i = 0; $i -lt $Text.Length; $i++) {
        $c = $Text[$i]

        if ($inString) {
            [void]$sb.Append($c)
            if ($escaped) {
                $escaped = $false
            } elseif ($c -eq '\') {
                $escaped = $true
            } elseif ($c -eq '"') {
                $inString = $false
            }
            continue
        }

        if ($c -eq '"') {
            $inString = $true
            [void]$sb.Append($c)
            continue
        }

        if ($c -eq ',') {
            $j = $i + 1
            while ($j -lt $Text.Length -and [char]::IsWhiteSpace($Text[$j])) { $j++ }
            if ($j -lt $Text.Length -and ($Text[$j] -eq '}' -or $Text[$j] -eq ']')) {
                continue
            }
        }

        [void]$sb.Append($c)
    }

    return $sb.ToString()
}

function ConvertFrom-JsoncText {
    param([string]$Text)

    $withoutComments = Remove-JsonComments -Text $Text
    $compatible = Remove-JsonTrailingCommas -Text $withoutComments
    return ($compatible | ConvertFrom-Json)
}

function Get-JsonProperty {
    param(
        [psobject]$Object,
        [string]$Name
    )

    if ($null -eq $Object) { return $null }
    $property = $Object.psobject.Properties[$Name]
    if ($null -eq $property) { return $null }
    return $property.Value
}

function Set-JsonProperty {
    param(
        [psobject]$Object,
        [string]$Name,
        [AllowNull()]
        [object]$Value
    )

    $property = $Object.psobject.Properties[$Name]
    if ($null -eq $property) {
        $Object | Add-Member -MemberType NoteProperty -Name $Name -Value $Value
    } else {
        $property.Value = $Value
    }
}

function Ensure-JsonObjectProperty {
    param(
        [psobject]$Object,
        [string]$Name
    )

    $value = Get-JsonProperty -Object $Object -Name $Name
    if ($null -eq $value -or -not ($value -is [pscustomobject])) {
        $value = [pscustomobject][ordered]@{}
        Set-JsonProperty -Object $Object -Name $Name -Value $value
    }
    Write-Output -NoEnumerate $value
}

function Get-JsonArrayAsList {
    param(
        [psobject]$Object,
        [string]$Name
    )

    $list = New-Object System.Collections.ArrayList
    $existing = Get-JsonProperty -Object $Object -Name $Name
    if ($null -ne $existing) {
        foreach ($item in @($existing)) {
            [void]$list.Add($item)
        }
    }
    Write-Output -NoEnumerate $list
}

function Test-SFMonoInstalled {
    $fontKeys = @(
        'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts',
        'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'
    )

    foreach ($fontKey in $fontKeys) {
        if (-not (Test-Path $fontKey)) { continue }
        try {
            $key = Get-Item -Path $fontKey -ErrorAction Stop
            foreach ($name in $key.GetValueNames()) {
                if ($name -match '^SF Mono\b') { return $true }
            }
        } catch {
        }
    }

    $fontDirs = @(
        (Join-Path $env:WINDIR 'Fonts'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts')
    )
    foreach ($fontDir in $fontDirs) {
        if (-not (Test-Path $fontDir)) { continue }
        $fontFile = Get-ChildItem -Path $fontDir -Filter 'SFMono*.*' -File -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($null -ne $fontFile) { return $true }
    }

    return $false
}

function Get-WTSettingsPaths {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'),
        (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json'),
        (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminalCanary_8wekyb3d8bbwe\LocalState\settings.json'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\settings.json')
    )

    $existing = @()
    foreach ($candidate in $candidates) {
        if ((Test-Path -LiteralPath $candidate -PathType Leaf) -and $existing -notcontains $candidate) {
            $existing += $candidate
        }
    }
    if ($existing.Count -gt 0) { return $existing }

    $stableParent = Split-Path $candidates[0] -Parent
    if (Test-Path $stableParent) {
        return @($candidates[0])
    }

    return @()
}

function New-BaseWTSettings {
    return [pscustomobject][ordered]@{
        '$schema' = 'https://aka.ms/terminal-profiles-schema'
        profiles  = [pscustomobject][ordered]@{
            list = @()
        }
    }
}

if ($SettingsPath) {
    $settingsPaths = @($SettingsPath)
} else {
    $settingsPaths = @(Get-WTSettingsPaths)
}

if ($settingsPaths.Count -eq 0) {
    throw 'Windows Terminal settings.json was not found. Start Windows Terminal once and run setup again.'
}

$desiredKeybindings = @(
    [ordered]@{ id = 'Terminal.CopyToClipboard'; keys = 'ctrl+c' },
    [ordered]@{ id = 'Terminal.PasteFromClipboard'; keys = 'ctrl+v' },
    [ordered]@{ id = 'Terminal.DuplicatePaneAuto'; keys = 'alt+shift+d' },
    [ordered]@{ id = $null; keys = 'f11' },
    [ordered]@{ id = 'Terminal.ToggleFullscreen'; keys = 'alt+enter' }
)

$sfMonoInstalled = Test-SFMonoInstalled
$updatedPaths = @()

foreach ($path in $settingsPaths) {
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        $raw = [System.IO.File]::ReadAllText($path)
        if ([string]::IsNullOrWhiteSpace($raw)) {
            $settings = New-BaseWTSettings
        } else {
            try {
                $settings = ConvertFrom-JsoncText -Text $raw
            } catch {
                throw "Unable to parse Windows Terminal settings '$path': $($_.Exception.Message)"
            }
        }
    } else {
        $settings = New-BaseWTSettings
    }

    Set-JsonProperty -Object $settings -Name 'defaultProfile' -Value $ProfileGuid
    Set-JsonProperty -Object $settings -Name 'launchMode' -Value 'maximized'
    Set-JsonProperty -Object $settings -Name 'copyOnSelect' -Value $true
    Set-JsonProperty -Object $settings -Name 'warning.confirmCloseAllTabs' -Value $false
    Set-JsonProperty -Object $settings -Name 'warning.multiLinePaste' -Value 'never'

    if ($sfMonoInstalled) {
        $profiles = Ensure-JsonObjectProperty -Object $settings -Name 'profiles'
        $defaults = Ensure-JsonObjectProperty -Object $profiles -Name 'defaults'
        Set-JsonProperty -Object $defaults -Name 'background' -Value '#162130'
        Set-JsonProperty -Object $defaults -Name 'colorScheme' -Value 'Dimidium'
        $font = Ensure-JsonObjectProperty -Object $defaults -Name 'font'
        Set-JsonProperty -Object $font -Name 'face' -Value 'SF Mono'
        Set-JsonProperty -Object $font -Name 'size' -Value 11
    }

    $keybindingList = Get-JsonArrayAsList -Object $settings -Name 'keybindings'
    foreach ($desired in $desiredKeybindings) {
        for ($i = $keybindingList.Count - 1; $i -ge 0; $i--) {
            $item = $keybindingList[$i]
            $itemKeys = Get-JsonProperty -Object $item -Name 'keys'
            $itemId = Get-JsonProperty -Object $item -Name 'id'
            $sameKeys = ($null -ne $itemKeys -and $itemKeys -eq $desired.keys)
            $sameId = ($null -ne $desired.id -and $null -ne $itemId -and $itemId -eq $desired.id)
            if ($sameKeys -or $sameId) {
                $keybindingList.RemoveAt($i)
            }
        }
        [void]$keybindingList.Add([pscustomobject][ordered]@{
            id   = $desired.id
            keys = $desired.keys
        })
    }
    Set-JsonProperty -Object $settings -Name 'keybindings' -Value $keybindingList.ToArray()

    $parent = Split-Path $path -Parent
    if (-not (Test-Path $parent)) {
        New-Item -ItemType Directory -Force -Path $parent | Out-Null
    }

    if (Test-Path -LiteralPath $path -PathType Leaf) {
        $backupPath = "$path.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        Copy-Item -LiteralPath $path -Destination $backupPath -Force
    }

    $json = $settings | ConvertTo-Json -Depth 32
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($path, $json, $utf8NoBom)
    $updatedPaths += $path
}

Write-Output "SFMonoInstalled=$sfMonoInstalled"
foreach ($path in $updatedPaths) {
    Write-Output "Updated=$path"
}
