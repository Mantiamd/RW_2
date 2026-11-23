# Unattended in-game test: rebuilds the mod, starts Arma straight into the RW Test mission with a launcher preset's mods,
# lets the mission run its health check, smoke test and site tour (rwt\functions\fn_autorun.sqf), then closes Arma and
# summarizes the RPT with rpt.ps1. Takes about 25 minutes. Close the Arma 3 Launcher first and keep Steam running.
# Usage: powershell -ExecutionPolicy Bypass -File tools\test-run.ps1 [-Preset <name>] [-NoBuild] [-ProfilesDir <folder>]
#        [-ProfileName <name>] [-ExtraMods <ids>] [-TimeoutMin <n>]
# -Preset is a preset from the Arma 3 Launcher; its mods and their Steam dependencies are loaded. -ProfilesDir defaults to
# "Documents\Arma 3 - Other Profiles" when that folder exists (the launcher's -profiles folder), else the game default.
# The RPT is copied to %TEMP%\RW_test_run. Exits 0 when the run finished with no script errors, 1 otherwise.

param(
    [string]$Preset = "RW2_testing",
    [switch]$NoBuild,
    [string]$ProfilesDir = "",
    [string]$ProfileName = "",
    # Extra mods by launcher ID (steam:<id> or local:<folder>). The default is the RTBF dependencies (Extras, Terrains
    # Core, Weapons, Mo Cay) that the launcher adds for Tien Giang at launch but its Steam.json cache does not list.
    [string[]]$ExtraMods = @("steam:3024216281", "steam:3844092136", "steam:3419564379", "steam:3844087012"),
    [int]$StartTimeoutMin = 6,
    [int]$TimeoutMin = 45
)

$ErrorActionPreference = "Stop"

$root    = Split-Path $PSScriptRoot -Parent
$mission = Join-Path $root "missions\RW_Test.rtbf_tien_giang"
$flag    = Join-Path $mission "rwt\autorun.txt"
$outDir  = Join-Path $env:TEMP "RW_test_run"
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

$armaKey = Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Bohemia Interactive\arma 3' -ErrorAction SilentlyContinue
if (-not $armaKey -or -not $armaKey.main) { throw "Arma 3 install not found in the registry. Start Arma 3 once from Steam." }
$arma = $armaKey.main

if (Get-Process arma3_x64 -ErrorAction SilentlyContinue) { throw "Arma 3 is already running. Close it first." }
if (Get-Process arma3launcher -ErrorAction SilentlyContinue) {
    throw "The Arma 3 Launcher is open. Close it, because it can lock the build folder and interfere with the start."
}

if ($ProfilesDir -eq "") {
    $other = Join-Path ([Environment]::GetFolderPath("MyDocuments")) "Arma 3 - Other Profiles"
    if (Test-Path $other) { $ProfilesDir = $other }
}

# ---- Mod list from the launcher preset, plus the Steam dependencies the launcher adds on its own.
$launcher   = Join-Path $env:LOCALAPPDATA "Arma 3 Launcher"
$presetFile = Join-Path $launcher "Presets\$Preset.preset2"
if (-not (Test-Path -LiteralPath $presetFile)) { throw "Launcher preset '$Preset' not found at $presetFile" }
[xml]$presetXml = Get-Content -LiteralPath $presetFile -Raw

$extensions = @{}
foreach ($ext in (Get-Content (Join-Path $launcher "Steam.json") -Raw | ConvertFrom-Json).Extensions) { $extensions[$ext.Id] = $ext }

$mods = [System.Collections.Generic.List[string]]::new()
$queue = [System.Collections.Generic.Queue[string]]::new()
foreach ($id in @($presetXml.'addons-presets'.'published-ids'.id) + $ExtraMods) { if ($id) { $queue.Enqueue($id) } }
$seen = @{}
while ($queue.Count -gt 0) {
    $id = $queue.Dequeue()
    if ($seen[$id]) { continue }
    $seen[$id] = $true
    if ($id -like "local:*") {
        $mods.Add($id.Substring(6).TrimEnd('\'))
    } elseif ($extensions.ContainsKey($id)) {
        $ext = $extensions[$id]
        $mods.Add($ext.ExtensionPath)
        foreach ($dep in @($ext.SteamDependencies)) { if ($dep) { $queue.Enqueue("steam:$dep") } }
    } else {
        throw "Preset mod $id is not installed (not in the launcher's Steam.json)."
    }
}
# Creator DLCs are listed by Steam app ID and loaded by their folder name.
$dlcFolders = @{ "1227700" = "vn"; "1042220" = "gm"; "1681170" = "ws"; "1294440" = "csla"; "1175380" = "spe"; "2647760" = "rf"; "2647830" = "ef" }
$dlcs = foreach ($app in @($presetXml.'addons-presets'.'dlcs-appids'.id)) {
    if (-not $app) { continue }
    if ($dlcFolders.ContainsKey("$app")) { $dlcFolders["$app"] } else { Write-Warning "Unknown Creator DLC app ID $app is skipped." }
}
$modArg = (@($dlcs) + $mods) -join ";"
$missing = $mods | Where-Object { -not (Test-Path -LiteralPath $_) }
if ($missing) { throw "Mod folders not found: $($missing -join ', ')" }

# ---- Build, so the run tests the current source.
if (-not $NoBuild) {
    & powershell -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "build.ps1") | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "build.ps1 failed. Run it on its own to see why." }
    Write-Host "Build done."
}

# ---- Autotest config: Arma loads the mission straight away and quits at the end.
$cfg = Join-Path $outDir "autotest.cfg"
@"
class TestMissions
{
    class RWTest
    {
        campaign = "";
        mission = "$mission";
    };
};
"@ | Set-Content -Path $cfg -Encoding ascii

$rptFolder = if ($ProfilesDir) { $ProfilesDir } else { Join-Path $env:LOCALAPPDATA "Arma 3" }
$before = @(Get-ChildItem -LiteralPath $rptFolder -Filter *.rpt -ErrorAction SilentlyContinue | ForEach-Object FullName)

$argList = @("-skipIntro", "-noSplash", "-noPause", "-world=empty")
if ($ProfilesDir) { $argList += "`"-profiles=$ProfilesDir`"" }
if ($ProfileName) { $argList += "-name=$ProfileName" }
$argList += "`"-mod=$modArg`"", "`"-autotest=$cfg`""

$proc = $null; $rpt = $null; $outcome = "timed out"
try {
    # The mission runs the unattended test only while this file exists.
    "autorun" | Set-Content -Path $flag -Encoding ascii
    Write-Host "Starting Arma with $($mods.Count) mods from preset '$Preset'..."
    $proc = Start-Process -FilePath (Join-Path $arma "arma3_x64.exe") -ArgumentList ($argList -join " ") -WorkingDirectory $arma -PassThru
    $start = Get-Date; $started = $false; $lastProgress = ""
    while ($true) {
        Start-Sleep -Seconds 15
        $elapsed = ((Get-Date) - $start).TotalMinutes
        if (-not $rpt) {
            $rpt = Get-ChildItem -LiteralPath $rptFolder -Filter *.rpt -ErrorAction SilentlyContinue |
                Where-Object { $before -notcontains $_.FullName } |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
        }
        $text = if ($rpt) { Get-Content -LiteralPath $rpt -Raw -ErrorAction SilentlyContinue } else { "" }
        if (-not $started -and $text -match "RWT CHECK start") { $started = $true; Write-Host "Mission running." }
        if ($text -match "RWT AUTO done") { $outcome = "finished"; break }
        $proc.Refresh()
        if ($proc.HasExited) { $outcome = "Arma exited early (code $($proc.ExitCode))"; break }
        if (-not $started -and $elapsed -gt $StartTimeoutMin) { $outcome = "the mission did not start within $StartTimeoutMin min"; break }
        if ($elapsed -gt $TimeoutMin) { $outcome = "timed out after $TimeoutMin min"; break }
        $progress = ([regex]::Matches($text, "RWT AUTO TOUR begin [^\r\n]*") | Select-Object -Last 1).Value
        if ($progress -and $progress -ne $lastProgress) { Write-Host "  $($progress -replace '^RWT AUTO TOUR begin ', 'visiting ')"; $lastProgress = $progress }
    }
    Start-Sleep -Seconds 5
} finally {
    if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
    if (Test-Path -LiteralPath $flag) { Remove-Item -LiteralPath $flag -Force }
}

Write-Host "Run $outcome."
if (-not $rpt) { Write-Host "No new RPT was written in $rptFolder."; exit 1 }

Start-Sleep -Seconds 3
$copy = Join-Path $outDir ("RW_test_run_{0:yyyy-MM-dd_HH-mm}.rpt" -f (Get-Date))
Copy-Item -LiteralPath $rpt $copy
Write-Host "RPT copied to $copy"
Write-Host ""
& powershell -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "rpt.ps1") -Path $copy

$errors = ([regex]::Matches((Get-Content -LiteralPath $copy -Raw), "Error in expression")).Count
if ($outcome -eq "finished" -and $errors -eq 0) { exit 0 } else { exit 1 }
