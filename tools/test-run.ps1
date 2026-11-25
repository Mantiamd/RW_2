# Unattended RW Test run. Copies missions\RW_Test.rtbf_tien_giang to a run folder, launches Arma straight into that
# copy with the mods from a launcher preset, waits for the run to end, and writes the results next to it. Nothing is
# written inside RW_2 except the build in Finished\RW_2 (skip it with -NoBuild). Close the Arma 3 Launcher first, keep
# Steam running, and don't touch the Arma window while it runs.
#
#   -Mode catalog (default): smoke test of rwt\catalog.txt, then a tour of every catalog site. About 25 minutes.
#   -Mode import: plays -ImportFile (an rw_import.txt) and tours each instruction's grid. About 3 min + 25 s per
#                 instruction. Used by the E2E harness; tools\TEST_HARNESS.md is the contract for this mode.
#   -Mode mapindex: runs a Map Index scan of Tien Giang with the module's default settings and writes the index to
#                 map_index.txt in the run folder. The scan also lands on the clipboard. Can take an hour or more.
#   -Mode probe: runs -ProbeFile (an SQF script, see tools\probes) in the mission and writes the lines it logs as
#                "RWT PROBE ..." to probe.txt in the run folder.
#   -World <name>: map for an import, mapindex or probe run (default rtbf_tien_giang), e.g. rtbf_november_seven. An
#                 import run without -World takes the map from the import header's "map".
#   -PerfFile <path>: import mode only. Longer visits and RWT PERF load lines (tools\TEST_HARNESS.md section 10).
#
# Usage: powershell -ExecutionPolicy Bypass -File tools\test-run.ps1 [-Mode catalog|import|mapindex|probe]
#        [-ImportFile <path>] [-DirectivesFile <path>] [-PerfFile <path>] [-ProbeFile <path>] [-World <name>] [-RunId <id>] [-NoBuild]
#        [-Preset <name>] [-StartTimeoutMin <n>] [-TimeoutMin <n>]
# Output: %TEMP%\RW_test_run\<RunId>\ with results.json, arma.rpt, the mission copy, and rw_export.txt (import mode),
#         map_index.txt (mapindex mode) or probe.txt (probe mode).
# Exit codes: 0 clean, 1 finished with problems, 2 did not start, 3 Arma exited early or timed out, 4 setup error.
# The last line of stdout is always "RWT RUN FOLDER <path>" once the run folder exists.

param(
    [ValidateSet("catalog", "import", "mapindex", "probe")][string]$Mode = "catalog",
    [string]$ImportFile = "",
    [string]$DirectivesFile = "",
    [string]$PerfFile = "",
    [string]$ProbeFile = "",
    # Map to run on, as its CfgWorlds name. Import, mapindex and probe runs can use another map; the catalog tour
    # visits Tien Giang grids. An import run takes the import header's map unless -World is given. The map's mod must
    # be in the preset or -ExtraMods.
    [string]$World = "rtbf_tien_giang",
    [string]$RunId = "",
    [switch]$NoBuild,
    # Build the run folder and the mission copy, print the run folder, and stop: no Arma, no preset, no build. For a
    # dedicated server, which gets the copy by other means (see tools\TEST_HARNESS.md section 9).
    [switch]$PrepareOnly,
    [string]$Preset = "RW2_testing",
    [string]$ProfilesDir = "",
    [string]$ProfileName = "",
    # Extra mods by launcher ID (steam:<id> or local:<folder>). The default is the RTBF dependencies (Extras, Terrains
    # Core, Weapons, Mo Cay) that the launcher adds for Tien Giang at launch but its Steam.json cache does not list.
    [string[]]$ExtraMods = @("steam:3024216281", "steam:3844092136", "steam:3419564379", "steam:3844087012"),
    [int]$StartTimeoutMin = 6,
    [int]$TimeoutMin = 0
)

$ErrorActionPreference = "Stop"
$utf8 = New-Object Text.UTF8Encoding $false
# $PSScriptRoot is empty in parameter defaults on Windows PowerShell 5.1, so paths are resolved here.
$toolsDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$template = Join-Path (Split-Path $toolsDir -Parent) "missions\RW_Test.rtbf_tien_giang"
$runFolder = $null
$result = [ordered]@{
    runId = $RunId; mode = $Mode; world = ""; exitCode = 4; outcome = "setup error"; campaignId = ""; cycle = -1; loaded = $false
    instructions = @(); globalWarnings = @(); directives = @(); scriptErrors = 0
    exportChars = 0; exportOk = $false; mapIndexChars = 0; mapIndexOk = $false; rptPath = ""; startedAt = (Get-Date).ToString("o"); durationSec = 0; setupError = ""
}

function Finish([int]$code, [string]$outcome) {
    $result.exitCode = $code
    $result.outcome = $outcome
    $result.durationSec = [int]((Get-Date) - [datetime]$result.startedAt).TotalSeconds
    if ($runFolder) {
        [IO.File]::WriteAllText((Join-Path $runFolder "results.json"), ($result | ConvertTo-Json -Depth 8), $utf8)
        Write-Host "RWT RUN FOLDER $runFolder"
    }
    exit $code
}

# ---------------------------------------------------------------- setup (any failure: exit 4)
try {
    if ($RunId -eq "") { $RunId = Get-Date -Format "yyyyMMdd_HHmmss" }
    if ($RunId -notmatch '^[A-Za-z0-9_-]{1,64}$') { $RunId = ""; throw "RunId must match [A-Za-z0-9_-]{1,64}." }
    $result.runId = $RunId
    $target = Join-Path (Join-Path $env:TEMP "RW_test_run") $RunId
    if (Test-Path -LiteralPath $target) { throw "Run folder $target already exists. Pick another RunId." }
    $runFolder = (New-Item -ItemType Directory -Path $target -Force).FullName

    if ($Mode -eq "import") {
        if (-not $ImportFile) { throw "-Mode import needs -ImportFile." }
        if (-not (Test-Path -LiteralPath $ImportFile)) { throw "Import file not found: $ImportFile" }
        if ($DirectivesFile -and -not (Test-Path -LiteralPath $DirectivesFile)) { throw "Directives file not found: $DirectivesFile" }
        if ($PerfFile -and -not (Test-Path -LiteralPath $PerfFile)) { throw "Perf file not found: $PerfFile" }
        # The import is for one map, so the run follows its header unless -World says otherwise.
        if (-not $PSBoundParameters.ContainsKey("World")) {
            $hdrMap = [regex]::Match([IO.File]::ReadAllText((Resolve-Path -LiteralPath $ImportFile).Path), '\[\s*"map"\s*,\s*"([A-Za-z0-9_]+)"\s*\]')
            if ($hdrMap.Success) { $World = $hdrMap.Groups[1].Value }
        }
    } elseif ($ImportFile -or $DirectivesFile -or $PerfFile) { throw "-ImportFile, -DirectivesFile and -PerfFile need -Mode import." }
    if ($Mode -eq "probe") {
        if (-not $ProbeFile) { throw "-Mode probe needs -ProbeFile." }
        if (-not (Test-Path -LiteralPath $ProbeFile)) { throw "Probe file not found: $ProbeFile" }
    } elseif ($ProbeFile) { throw "-ProbeFile needs -Mode probe." }
    if ($World -notmatch '^[A-Za-z0-9_]{1,64}$') { throw "-World must be a CfgWorlds name such as rtbf_tien_giang." }
    if ($World -ne "rtbf_tien_giang" -and $Mode -eq "catalog") { throw "-World does not work with -Mode catalog: the catalog sites are on Tien Giang." }
    $result.world = $World
    if (-not $PrepareOnly) {
        if (Get-Process arma3_x64 -ErrorAction SilentlyContinue) { throw "Arma 3 is already running. Close it first." }
        if (Get-Process arma3launcher -ErrorAction SilentlyContinue) {
            throw "The Arma 3 Launcher is open. Close it, because it can lock the build folder and interfere with the start."
        }
        $armaKey = Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Bohemia Interactive\arma 3' -ErrorAction SilentlyContinue
        if (-not $armaKey -or -not $armaKey.main) { throw "Arma 3 install not found in the registry. Start Arma 3 once from Steam." }
        $arma = $armaKey.main
    }

    # ---- Run copy of RW_Test. The flag file tells the mission which mode to run.
    # Arma takes the map from the mission folder's suffix, so the copy's name picks the world.
    $mission = Join-Path $runFolder "RW_Test.$World"
    Copy-Item -LiteralPath $template -Destination $mission -Recurse
    Remove-Item -LiteralPath (Join-Path $mission "rwt\autorun.txt") -ErrorAction SilentlyContinue
    $count = 0
    if ($Mode -eq "import") {
        $importText = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $ImportFile).Path, $utf8)
        $m = [regex]::Match($importText, '\[\s*"campaignId"\s*,\s*"([^"\r\n]*)"\s*\]')
        if (-not $m.Success -or $m.Groups[1].Value -eq "") { throw "No non-empty campaignId string in the import header." }
        $result.campaignId = $m.Groups[1].Value
        $c = [regex]::Match($importText, '\[\s*"cycle"\s*,\s*(-?\d+)\s*\]')
        if ($c.Success) { $result.cycle = [int]$c.Groups[1].Value }
        [IO.File]::WriteAllText((Join-Path $mission "rw_import.txt"), $importText, $utf8)
        if ($DirectivesFile) { Copy-Item -LiteralPath $DirectivesFile -Destination (Join-Path $mission "rwt\directives.txt") }
        # Perf sampling lengthens the run: the baseline and settle, plus the longer visits and contact waits.
        $perfExtraSec = 0
        if ($PerfFile) {
            Copy-Item -LiteralPath $PerfFile -Destination (Join-Path $mission "rwt\perf.txt")
            $perfText = [IO.File]::ReadAllText($PerfFile)
            $perfValue = { param($key, $default) $m = [regex]::Match($perfText, '\[\s*"' + $key + '"\s*,\s*(\d+(?:\.\d+)?)\s*\]'); if ($m.Success) { [double]$m.Groups[1].Value } else { $default } }
            $contacts = 0
            if ($DirectivesFile) { $contacts = ([regex]::Matches([IO.File]::ReadAllText($DirectivesFile), '\[\s*"contact"\s*,')).Count }
            $importCount = ([regex]::Matches($importText, '\[\s*"id"\s*,')).Count
            $perfExtraSec = (& $perfValue "baseline" 0) + (& $perfValue "settle" 0) +
                $importCount * [math]::Max(0, (& $perfValue "dwell" 25) - 25) + $contacts * [math]::Max(0, (& $perfValue "contactDwell" 25) - 25)
        }
        # Campaign Core must expect the import's campaign ID, so the copy's Core module gets it.
        $sqmPath = Join-Path $mission "mission.sqm"
        $sqm = [IO.File]::ReadAllText($sqmPath, $utf8)
        $idPattern = '(property="RW_Core_Module_CampaignId";[^}]*?value=")([^"]*)(")'
        if (-not [regex]::IsMatch($sqm, $idPattern)) { throw "RW_Test's mission.sqm has no Campaign ID attribute on its RW Core module." }
        $campaignId = $result.campaignId
        $sqm = [regex]::Replace($sqm, $idPattern, { param($x) $x.Groups[1].Value + $campaignId + $x.Groups[3].Value }, 1)
        [IO.File]::WriteAllText($sqmPath, $sqm, $utf8)
        $count = ([regex]::Matches($importText, '\[\s*"id"\s*,')).Count
    }
    if ($Mode -eq "probe") { Copy-Item -LiteralPath $ProbeFile -Destination (Join-Path $mission "rwt\probe.sqf") }
    [IO.File]::WriteAllText((Join-Path $mission "rwt\autorun.txt"), $Mode, $utf8)
    # Logged as "RWT RUN ID <id>" before "RWT AUTO start", so one run can be cut out of a shared server RPT.
    [IO.File]::WriteAllText((Join-Path $mission "rwt\runid.txt"), $RunId, $utf8)
    if ($PrepareOnly) {
        Write-Host "Prepared $mission"
        Finish 0 "prepared"
    }
    if ($TimeoutMin -le 0) {
        $TimeoutMin = switch ($Mode) { "import" { 10 + [math]::Ceiling(0.5 * $count) + [math]::Ceiling($perfExtraSec / 60) } "mapindex" { 240 } "probe" { 60 } default { 45 } }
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
        & powershell -ExecutionPolicy Bypass -File (Join-Path $toolsDir "build.ps1") | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "build.ps1 failed. Run it on its own to see why." }
        Write-Host "Build done."
    }

    # ---- Autotest config: Arma loads the mission straight away and quits at the end.
    $cfg = Join-Path $runFolder "autotest.cfg"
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
} catch {
    $result.setupError = "$_"
    Write-Host "Setup error: $_"
    Finish 4 "setup error"
}

# ---------------------------------------------------------------- run
$rptFolder = if ($ProfilesDir) { $ProfilesDir } else { Join-Path $env:LOCALAPPDATA "Arma 3" }
$before = @(Get-ChildItem -LiteralPath $rptFolder -Filter *.rpt -ErrorAction SilentlyContinue | ForEach-Object FullName)
$argList = @("-skipIntro", "-noSplash", "-noPause", "-world=empty")
if ($ProfilesDir) { $argList += "`"-profiles=$ProfilesDir`"" }
if ($ProfileName) { $argList += "-name=$ProfileName" }
$argList += "`"-mod=$modArg`"", "`"-autotest=$cfg`""
$progressPattern = switch ($Mode) {
    "import" { "RWT IMPORT BEGIN " } "mapindex" { "RW Map Index: " } "probe" { "RWT PROBE progress " } default { "RWT AUTO TOUR begin " }
}

$proc = $null; $rpt = $null; $code = 3; $outcome = "timed out"; $text = ""
# Arma keeps the RPT open for writing, and File.ReadAllText refuses a file someone else is writing to, so it is
# opened with FileShare.ReadWrite. Returns $null when the read fails.
function Read-Rpt([string]$path) {
    try {
        $stream = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
        try { return (New-Object IO.StreamReader($stream, $utf8)).ReadToEnd() } finally { $stream.Dispose() }
    } catch { return $null }
}
# A map scan keeps the game busy from the first seconds, so its start line can reach the RPT late.
if ($Mode -eq "mapindex" -and -not $PSBoundParameters.ContainsKey("StartTimeoutMin")) { $StartTimeoutMin = 20 }
try {
    Write-Host "Starting Arma in $Mode mode with $($mods.Count) mods from preset '$Preset' (timeout $TimeoutMin min)..."
    $proc = Start-Process -FilePath (Join-Path $arma "arma3_x64.exe") -ArgumentList ($argList -join " ") -WorkingDirectory $arma -PassThru
    $start = Get-Date; $started = $false; $printedProgress = 0
    while ($true) {
        Start-Sleep -Seconds 15
        $elapsed = ((Get-Date) - $start).TotalMinutes
        if (-not $rpt) {
            $rpt = Get-ChildItem -LiteralPath $rptFolder -Filter *.rpt -ErrorAction SilentlyContinue |
                Where-Object { $before -notcontains $_.FullName } |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
        }
        if ($rpt) { $read = Read-Rpt $rpt; if ($null -ne $read) { $text = $read } }
        if (-not $started -and $text -match "RWT (CHECK start|AUTO start)") { $started = $true; Write-Host "Mission running." }
        if ($text -match "RWT AUTO done") { $code = 0; $outcome = "finished"; break }
        $proc.Refresh()
        if ($proc.HasExited) {
            # Arma can write its last lines as it closes, after this pass read the RPT.
            if ($rpt) { $read = Read-Rpt $rpt; if ($null -ne $read) { $text = $read } }
            if ($text -match "RWT AUTO done") { $code = 0; $outcome = "finished" } else { $code = 3; $outcome = "arma exited early" }
            break
        }
        if (-not $started -and $elapsed -gt $StartTimeoutMin) {
            Write-Host "No mission start line after $StartTimeoutMin min (RPT $(if ($rpt) { "$rpt, $($text.Length) characters read" } else { 'not found' }))."
            $code = 2; $outcome = "did not start"; break
        }
        if ($elapsed -gt $TimeoutMin) { $code = 3; $outcome = "timed out"; break }
        # Several progress lines can land between two checks, so every line not printed yet is printed.
        $progressLines = @([regex]::Matches($text, "$progressPattern[^\r\n]*") | ForEach-Object { $_.Value })
        $verb = switch ($Mode) { "mapindex" { "scan" } "probe" { "probe" } default { "visiting" } }
        for ($i = $printedProgress; $i -lt $progressLines.Count; $i++) {
            # The module's progress lines are logged as quoted strings, so the closing quote is trimmed.
            Write-Host "  $verb $($progressLines[$i].Substring($progressPattern.Length).TrimEnd('"'))"
        }
        $printedProgress = [math]::Max($printedProgress, $progressLines.Count)
    }
    Start-Sleep -Seconds 5
} finally {
    if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
}

Write-Host "Run $outcome."
if (-not $rpt) { Write-Host "No new RPT was written in $rptFolder."; Finish ([math]::Max($code, 2)) $outcome }
Start-Sleep -Seconds 3
$copy = Join-Path $runFolder "arma.rpt"
Copy-Item -LiteralPath $rpt $copy
$result.rptPath = $copy
$text = [IO.File]::ReadAllText($copy, $utf8)
$result.scriptErrors = ([regex]::Matches($text, "Error in expression")).Count

# ---------------------------------------------------------------- import mode: parse the RWT lines and the export
if ($Mode -eq "import") {
    $result.loaded = $text -match "RWT IMPORT LOADED "
    $instructions = @()
    foreach ($mm in [regex]::Matches($text, '(?m)RWT IMPORT (PASS|WARN|ERROR|SKIP) (\S+) (\S+) : ([^\r\n]*)')) {
        $warns = @()
        if ($mm.Groups[1].Value -eq "WARN") { $warns = @($mm.Groups[4].Value -split ' \|\| ') }
        $instructions += [ordered]@{ id = $mm.Groups[2].Value; type = $mm.Groups[3].Value; status = $mm.Groups[1].Value; warnings = $warns; detail = $mm.Groups[4].Value }
    }
    $result.instructions = $instructions
    $result.globalWarnings = @([regex]::Matches($text, '(?m)RWT IMPORT GLOBALWARN : ([^\r\n]*)') | ForEach-Object { $_.Groups[1].Value })
    $directives = @()
    foreach ($mm in [regex]::Matches($text, '(?m)RWT DIRECTIVE (OK|FAIL) (\S+) (\S+) : ([^\r\n]*)')) {
        $directives += [ordered]@{ verb = $mm.Groups[2].Value; id = $mm.Groups[3].Value; ok = ($mm.Groups[1].Value -eq "OK"); detail = $mm.Groups[4].Value }
    }
    $result.directives = $directives
    # Perf samples stay in arma.rpt (TEST_HARNESS.md section 10); only their count and any errors are kept here.
    $result.perfLines = ([regex]::Matches($text, '(?m)RWT PERF (baseline|before|sample|after|settle) ')).Count
    $result.perfErrors = @([regex]::Matches($text, '(?m)RWT PERF ERROR - - : ([^\r\n]*)') | ForEach-Object { $_.Groups[1].Value })

    # Rejoin the export parts and check the character count (UTF-16 units, the same as JS String.length).
    $b = [regex]::Match($text, '(?m)RWT EXPORT begin 1 (\d+)')
    $e = [regex]::Match($text, '(?m)RWT EXPORT end (\d+)')
    if ($b.Success -and $e.Success) {
        $chars = [int]$b.Groups[1].Value
        $result.exportChars = $chars
        $sb = New-Object Text.StringBuilder
        foreach ($p in [regex]::Matches($text, '(?m)RWT EXPORT line 1 (\d+) ([^\r\n]*)')) { [void]$sb.Append($p.Groups[2].Value) }
        $export = $sb.ToString()
        if ($export.Length -eq $chars) {
            [IO.File]::WriteAllText((Join-Path $runFolder "rw_export.txt"), $export, $utf8)
            $result.exportOk = $true
        } else {
            Write-Host "Export length $($export.Length) does not match $chars; rw_export.txt not written."
        }
    }
}

# ---------------------------------------------------------------- mapindex mode: rejoin the index
if ($Mode -eq "mapindex") {
    $b = [regex]::Match($text, '(?m)RWT MAPINDEX begin (\d+)')
    $e = [regex]::Match($text, '(?m)RWT MAPINDEX end (\d+)')
    if ($b.Success -and $e.Success) {
        $chars = [int]$b.Groups[1].Value
        $result.mapIndexChars = $chars
        $sb = New-Object Text.StringBuilder
        foreach ($p in [regex]::Matches($text, '(?m)RWT MAPINDEX line (\d+) ([^\r\n]*)')) { [void]$sb.Append($p.Groups[2].Value) }
        $index = $sb.ToString()
        if ($index.Length -eq $chars) {
            [IO.File]::WriteAllText((Join-Path $runFolder "map_index.txt"), $index, $utf8)
            $result.mapIndexOk = $true
        } else {
            Write-Host "Map index length $($index.Length) does not match $chars; map_index.txt not written."
        }
    }
}

# ---------------------------------------------------------------- probe mode: gather the probe lines
if ($Mode -eq "probe") {
    $probeLines = @([regex]::Matches($text, '(?m)RWT PROBE ([^\r\n]*)') | ForEach-Object { $_.Groups[1].Value })
    [IO.File]::WriteAllText((Join-Path $runFolder "probe.txt"), ($probeLines -join "`r`n"), $utf8)
    Write-Host "Probe wrote $($probeLines.Count) lines to probe.txt."
}

# ---------------------------------------------------------------- summary and verdict
Write-Host ""
& powershell -ExecutionPolicy Bypass -File (Join-Path $toolsDir "rpt.ps1") -Path $copy
if ($code -eq 0) {
    $problems = $result.scriptErrors -gt 0
    if ($Mode -eq "import") {
        $problems = $problems -or -not $result.loaded -or -not $result.exportOk -or ($text -match "RWT IMPORT ERROR") -or
            @($result.instructions | Where-Object { $_.status -in @("WARN", "ERROR") }).Count -gt 0 -or
            @($result.directives | Where-Object { -not $_.ok }).Count -gt 0 -or $result.perfErrors.Count -gt 0
    }
    if ($Mode -eq "mapindex") { $problems = $problems -or -not $result.mapIndexOk }
    if ($problems) { $code = 1 }
}
if ($Mode -eq "import") {
    Write-Host ("Import run {0}: {1} instructions, {2} script errors, export {3}." -f $outcome, @($result.instructions).Count, $result.scriptErrors, $(if ($result.exportOk) { "ok" } else { "missing" }))
}
if ($Mode -eq "mapindex") {
    $state = if ($result.mapIndexOk) { "written ($($result.mapIndexChars) characters)" } else { "missing" }
    Write-Host ("Map index run {0}: {1} script errors, map_index.txt {2}." -f $outcome, $result.scriptErrors, $state)
}
Finish $code $outcome
