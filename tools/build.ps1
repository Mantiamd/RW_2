# Packs every addon under addons\ into Finished\RW_2, rebuilding that folder from scratch each run.
# Usage: powershell -ExecutionPolicy Bypass -File tools\build.ps1 [-Root <RW_2 source>] [-Out <folder>]
#   -Root: another RW_2 source tree, such as a git worktree of an older commit (default: this one).
#   -Out: the build folder (default Finished\RW_2 beside RW_2). Used for side builds, such as an older client build for
#         test-run.ps1 -ClientModPath. Rebuilt from scratch like the default.

param([string]$Root = "", [string]$Out = "")

$ErrorActionPreference = "Stop"

$root    = if ($Root) { (Resolve-Path -LiteralPath $Root).Path } else { Split-Path $PSScriptRoot -Parent }
# No "@" prefix: the launcher adds it, and including it here produces "@@RW_2".
$out     = if ($Out) { [IO.Path]::GetFullPath($Out) } else { Join-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) "Finished\RW_2" }

# Arma 3 Tools records its install path here, so the build follows the install if it moves drives.
$toolsKey = Get-ItemProperty 'HKCU:\Software\Bohemia Interactive\arma 3 tools' -ErrorAction SilentlyContinue
if (-not $toolsKey) { throw "Arma 3 Tools install not found in the registry. Run Arma 3 Tools once from Steam." }
$builder = Join-Path $toolsKey.path "AddonBuilder\AddonBuilder.exe"

if (-not (Test-Path $builder)) { throw "Addon Builder not found at $builder" }
if (-not (Get-Process steam -ErrorAction SilentlyContinue)) {
    throw "Steam is not running. Addon Builder needs Steam to find Arma 3 Tools, so start Steam and try again."
}

if (Test-Path $out) {
    # Fails if Arma or the launcher holds a lock on a PBO; stop rather than ship a partial build.
    Remove-Item $out -Recurse -Force
}
New-Item -ItemType Directory -Path "$out\addons" -Force | Out-Null

foreach ($addon in Get-ChildItem "$root\addons" -Directory) {
    $prefixFile = Join-Path $addon.FullName '$PBOPREFIX$'
    if (-not (Test-Path -LiteralPath $prefixFile)) { throw "Missing `$PBOPREFIX`$ in $($addon.Name)" }
    $prefix = (Get-Content -LiteralPath $prefixFile -Raw).Trim().TrimStart('\')

    Write-Host "Packing $($addon.Name) (prefix $prefix)..."
    # Start-Process -Wait is needed because AddonBuilder is a GUI app and would otherwise return immediately.
    $argLine = "`"$($addon.FullName)`" `"$out\addons`" -clear -packonly -prefix=$prefix"
    $proc = Start-Process -FilePath $builder -ArgumentList $argLine -Wait -PassThru -NoNewWindow
    if ($proc.ExitCode -ne 0) { throw "Addon Builder failed on $($addon.Name) (exit code $($proc.ExitCode))" }
    $pbo = Join-Path "$out\addons" "$($addon.Name).pbo"
    if (-not (Test-Path $pbo)) { throw "Addon Builder did not write $pbo" }
}

Copy-Item "$root\mod.cpp" $out
Copy-Item "$root\mod.paa" $out

Write-Host "Build complete: $out"
