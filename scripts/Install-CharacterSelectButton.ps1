[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$BaseLayoutPath,

    [Parameter(Mandatory = $true)]
    [string]$TargetLayoutPath,

    [string]$ButtonFragmentPath = (Join-Path $PSScriptRoot '..\layout\CharacterSelectWebButton.fragment.json')
)

$ErrorActionPreference = 'Stop'

$runningGame = Get-Process -Name D2RLoader, D2R -ErrorAction SilentlyContinue
if ($runningGame) {
    throw 'Close D2RLoader before changing the character-select layout; restart the game afterward.'
}

if (-not (Test-Path -LiteralPath $ButtonFragmentPath -PathType Leaf)) {
    throw "Button fragment not found: $ButtonFragmentPath"
}

$button = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $ButtonFragmentPath).Path).Trim()
$null = $button | ConvertFrom-Json
if ($button -notmatch '"name"\s*:\s*"GrailerWebButton"') {
    throw 'The button fragment does not contain the expected GrailerWebButton widget.'
}

if (Test-Path -LiteralPath $TargetLayoutPath -PathType Leaf) {
    $layout = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $TargetLayoutPath).Path)
} else {
    if (-not (Test-Path -LiteralPath $BaseLayoutPath -PathType Leaf)) {
        throw "Base character-select layout not found: $BaseLayoutPath"
    }
    $layout = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $BaseLayoutPath).Path)
}

if ($layout -match '"name"\s*:\s*"GrailerWebButton"') {
    Write-Output 'The character-select WEB button is already installed.'
    return
}

$root = [regex]::Match(
    $layout,
    '"type"\s*:\s*"CharacterSelectPanel"[\s\S]*?"children"\s*:\s*\[')
if (-not $root.Success) {
    throw 'Could not find the CharacterSelectPanel root children array in the layout.'
}

$childrenOpen = $root.Index + $root.Length - 1
$depth = 1
$inString = $false
$escaped = $false
$lineComment = $false
$blockComment = $false
$childrenClose = -1

for ($i = $childrenOpen + 1; $i -lt $layout.Length; $i++) {
    $character = $layout[$i]
    $nextCharacter = if ($i + 1 -lt $layout.Length) { $layout[$i + 1] } else { [char]0 }

    if ($lineComment) {
        if ($character -eq "`r" -or $character -eq "`n") { $lineComment = $false }
        continue
    }
    if ($blockComment) {
        if ($character -eq '*' -and $nextCharacter -eq '/') {
            $blockComment = $false
            $i++
        }
        continue
    }
    if ($inString) {
        if ($escaped) {
            $escaped = $false
        } elseif ($character -eq '\') {
            $escaped = $true
        } elseif ($character -eq '"') {
            $inString = $false
        }
        continue
    }

    if ($character -eq '"') {
        $inString = $true
    } elseif ($character -eq '/' -and $nextCharacter -eq '/') {
        $lineComment = $true
        $i++
    } elseif ($character -eq '/' -and $nextCharacter -eq '*') {
        $blockComment = $true
        $i++
    } elseif ($character -eq '[') {
        $depth++
    } elseif ($character -eq ']') {
        $depth--
        if ($depth -eq 0) {
            $childrenClose = $i
            break
        }
    }
}

if ($childrenClose -lt 0) {
    throw 'Could not find the end of the CharacterSelectPanel children array.'
}

$childrenContent = $layout.Substring(
    $childrenOpen + 1, $childrenClose - $childrenOpen - 1)
$trailingWhitespace = [regex]::Match($childrenContent, '\s*$').Value
$contentEnd = $childrenContent.Length - $trailingWhitespace.Length
$contentBody = $childrenContent.Substring(0, $contentEnd)
$separator = if ($contentBody.TrimEnd().EndsWith(',')) { '' } else { ',' }
$newline = if ($layout.Contains("`r`n")) { "`r`n" } else { "`n" }
$indentedButton = '        ' + ($button -replace "`r?`n", "$newline        ")

$updatedLayout = $layout.Substring(0, $childrenOpen + 1) +
    $contentBody + $separator + $newline + $indentedButton + $newline +
    $trailingWhitespace + $layout.Substring($childrenClose)

$targetDirectory = Split-Path -Parent $TargetLayoutPath
if (-not (Test-Path -LiteralPath $targetDirectory -PathType Container)) {
    $null = New-Item -ItemType Directory -Path $targetDirectory -Force
}

if (Test-Path -LiteralPath $TargetLayoutPath -PathType Leaf) {
    $backupPath = "$TargetLayoutPath.pre-webbrowser-$(Get-Date -Format 'yyyyMMdd_HHmmss').bak"
    Copy-Item -LiteralPath $TargetLayoutPath -Destination $backupPath
    Write-Output "Existing layout backed up to: $backupPath"
}

[IO.File]::WriteAllText(
    $TargetLayoutPath,
    $updatedLayout,
    [Text.UTF8Encoding]::new($false))

Write-Output "Installed the WEB button in: $TargetLayoutPath"
