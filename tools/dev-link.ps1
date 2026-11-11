# Links the source folders into the Arma 3 install so a game started with -filePatching loads the loose script files
# instead of the packed PBO. Run once; re-running replaces the links. -Remove deletes them.
# Usage: powershell -ExecutionPolicy Bypass -File tools\dev-link.ps1 [-Remove]

param([switch]$Remove)

$ErrorActionPreference = "Stop"

$root = Split-Path $PSScriptRoot -Parent

# Steam's installer records the game path here, so the links follow the install if it moves drives.
$armaKey = Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Bohemia Interactive\arma 3' -ErrorAction SilentlyContinue
if (-not $armaKey -or -not $armaKey.main) { throw "Arma 3 install not found in the registry. Start Arma 3 once from Steam." }
$arma = $armaKey.main

# File patching resolves a game path such as \rw_core\functions\fn_warn.sqf against the install folder, so each
# addon is linked under its PBO prefix.
$links = [ordered]@{}
foreach ($addon in Get-ChildItem "$root\addons" -Directory) {
    $prefixFile = Join-Path $addon.FullName '$PBOPREFIX$'
    if (-not (Test-Path -LiteralPath $prefixFile)) { throw "Missing `$PBOPREFIX`$ in $($addon.Name)" }
    $prefix = (Get-Content -LiteralPath $prefixFile -Raw).Trim().TrimStart('\')
    $links[$prefix] = $addon.FullName
}
$links["rw_tests"] = Join-Path $root "tests"

foreach ($name in $links.Keys) {
    $link = Join-Path $arma $name
    $item = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
    if ($item) {
        if ($item.LinkType -ne "Junction") { throw "$link exists and is not a junction, so it was left alone." }
        # rmdir removes only the junction; Remove-Item on a junction can delete the files it points to.
        cmd /c rmdir "`"$link`""
        if ($LASTEXITCODE -ne 0) { throw "Could not remove $link. Close Arma and try again." }
    }

    if ($Remove) {
        Write-Host "Removed $link"
        continue
    }

    New-Item -ItemType Directory -Path (Split-Path $link -Parent) -Force | Out-Null
    New-Item -ItemType Junction -Path $link -Target $links[$name] | Out-Null
    Write-Host "Linked $link -> $($links[$name])"
}

if (-not $Remove) { Write-Host "Start Arma with -filePatching to use the linked files." }
