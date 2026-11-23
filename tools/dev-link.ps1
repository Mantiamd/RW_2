# Links the source folders into the Arma 3 install so a game started with -filePatching loads the loose script files
# instead of the packed PBO, and links each mission under missions\ into the profile's missions folder so it shows up
# in Eden and the scenario list. Run once; re-running replaces the links. -Remove deletes them.
# Usage: powershell -ExecutionPolicy Bypass -File tools\dev-link.ps1 [-Remove] [-ArmaProfile <name>]
# -ArmaProfile picks a profile under "Documents\Arma 3 - Other Profiles"; without it the default profile is used.

param([switch]$Remove, [string]$ArmaProfile = "")

$ErrorActionPreference = "Stop"

$root = Split-Path $PSScriptRoot -Parent

# Steam's installer records the game path here, so the links follow the install if it moves drives.
$armaKey = Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Bohemia Interactive\arma 3' -ErrorAction SilentlyContinue
if (-not $armaKey -or -not $armaKey.main) { throw "Arma 3 install not found in the registry. Start Arma 3 once from Steam." }
$arma = $armaKey.main

$documents = [Environment]::GetFolderPath("MyDocuments")
$missionsDir = if ($ArmaProfile) {
    Join-Path $documents "Arma 3 - Other Profiles\$ArmaProfile\missions"
} else {
    Join-Path $documents "Arma 3\missions"
}

# Link path -> source folder.
$links = [ordered]@{}

# File patching resolves a game path such as \rw_core\functions\fn_warn.sqf against the install folder, so each
# addon is linked under its PBO prefix.
foreach ($addon in Get-ChildItem "$root\addons" -Directory) {
    $prefixFile = Join-Path $addon.FullName '$PBOPREFIX$'
    if (-not (Test-Path -LiteralPath $prefixFile)) { throw "Missing `$PBOPREFIX`$ in $($addon.Name)" }
    $prefix = (Get-Content -LiteralPath $prefixFile -Raw).Trim().TrimStart('\')
    $links[(Join-Path $arma $prefix)] = $addon.FullName
}

if (Test-Path "$root\missions") {
    foreach ($mission in Get-ChildItem "$root\missions" -Directory) {
        $links[(Join-Path $missionsDir $mission.Name)] = $mission.FullName
    }
}

# rmdir removes only the junction; Remove-Item on a junction can delete the files it points to.
function Remove-Junction([string]$link) {
    cmd /c rmdir "`"$link`""
    if ($LASTEXITCODE -ne 0) { throw "Could not remove $link. Close Arma and try again." }
}

# The old unit tests were linked as \rw_tests. They were replaced by the RW Test mission, so the link is retired.
$retired = Join-Path $arma "rw_tests"
$old = Get-Item -LiteralPath $retired -Force -ErrorAction SilentlyContinue
if ($old -and $old.LinkType -eq "Junction") {
    Remove-Junction $retired
    Write-Host "Removed retired link $retired"
}

foreach ($link in $links.Keys) {
    $item = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
    if ($item) {
        if ($item.LinkType -ne "Junction") { throw "$link exists and is not a junction, so it was left alone." }
        Remove-Junction $link
    }

    if ($Remove) {
        Write-Host "Removed $link"
        continue
    }

    New-Item -ItemType Directory -Path (Split-Path $link -Parent) -Force | Out-Null
    New-Item -ItemType Junction -Path $link -Target $links[$link] | Out-Null
    Write-Host "Linked $link -> $($links[$link])"
}

if (-not $Remove) { Write-Host "Start Arma with -filePatching to use the linked files." }
