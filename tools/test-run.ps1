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
#   -MissionHook <path>: a script run on the mission copy before the launch, with the copy's folder as its only
#                 argument (a .ps1 runs in Windows PowerShell, anything else runs as given). It may change the copy,
#                 for example install a recorder. A non-zero exit stops the run with exit 4. Works with -PrepareOnly.
#   -Dedicated: import or probe mode on a local dedicated server (arma3server_x64.exe, port -Port) with a local client
#                 that joins in a BLUFOR slot as the test player. The client opens a game window. The mission copy goes
#                 into Arma 3\MPMissions for the run and is removed afterwards. arma.rpt is the server's RPT, and
#                 client.rpt and any screenshots are kept next to it (tools\TEST_HARNESS.md section 9).
#                 A probe can have the client leave and join again, to see what a late joiner gets: it logs "RWT PROBE
#                 REJOIN close", then "RWT PROBE REJOIN open" (tools\TEST_HARNESS.md section 9).
#   -ClientModPath <folder>: -Dedicated only. The client loads this RW_2 build instead of Finished\RW_2, e.g. an older
#                 build for the version check probe. The server keeps Finished\RW_2. The server does not check
#                 signatures (verifySignatures = 0), so the build needs no key.
#
# Usage: powershell -ExecutionPolicy Bypass -File tools\test-run.ps1 [-Mode catalog|import|mapindex|probe]
#        [-ImportFile <path>] [-DirectivesFile <path>] [-PerfFile <path>] [-ProbeFile <path>] [-World <name>] [-RunId <id>] [-NoBuild]
#        [-MissionHook <path>] [-Dedicated [-ClientModPath <folder>]]
#        [-Preset <name>] [-StartTimeoutMin <n>] [-TimeoutMin <n>]
# Output: %TEMP%\RW_test_run\<RunId>\ with results.json, arma.rpt, the mission copy, and rw_export.txt (import mode),
#         map_index.txt (mapindex mode) or probe.txt (probe mode).
# Exit codes: 0 clean, 1 finished with problems (a probe with failed checks included), 2 did not start, 3 Arma exited
# early or timed out, 4 setup error.
# The last line of stdout is always "RWT RUN FOLDER <path>" once the run folder exists.

param(
    [ValidateSet("catalog", "import", "mapindex", "probe")][string]$Mode = "catalog",
    [string]$ImportFile = "",
    [string]$DirectivesFile = "",
    [string]$PerfFile = "",
    [string]$ProbeFile = "",
    # A script run on the mission copy before the launch (see the header).
    [string]$MissionHook = "",
    # Map to run on, as its CfgWorlds name. Import, mapindex and probe runs can use another map; the catalog tour
    # visits Tien Giang grids. An import run takes the import header's map unless -World is given. The map's mod must
    # be in the preset or -ExtraMods.
    [string]$World = "rtbf_tien_giang",
    [string]$RunId = "",
    [switch]$NoBuild,
    # Build the run folder and the mission copy, print the run folder, and stop: no Arma, no preset, no build. For a
    # dedicated server, which gets the copy by other means (see tools\TEST_HARNESS.md section 9).
    [switch]$PrepareOnly,
    # Run on a local dedicated server with a local client (see the header). Other sessions on this PC use 2402 and 2412.
    [switch]$Dedicated,
    # -Dedicated only: an RW_2 build folder for the client in place of Finished\RW_2 (see the header).
    [string]$ClientModPath = "",
    # Import runs: a screenshot of what each instruction spawned, at the end of its visit (TEST_HARNESS.md section 9).
    # Needs a client, so it is for -Dedicated runs, or single player.
    [switch]$Screenshots,
    [int]$Port = 2422,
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

# What a probe's own lines say about it, as @(verdict, the line it comes from):
#   fail        a RESULT FAIL line, failed checks in its summary, or a FAIL line and no result at all
#   pass        a RESULT PASS line or a summary, with nothing failed
#   unfinished  the script writes a result at its end, but this run has none
#   none        the script writes no result; many older probes only log facts
# The summaries in use: "summary: 1 of 38 checks failed", "summary: 25 pass, 0 fail", "summary: 0 fail(s)" and
# "26 checks, 0 failed".
function Get-ProbeVerdict([string[]]$lines, [string]$source) {
    $passLine = ""
    foreach ($line in $lines) {
        if ($line -cmatch '^RESULT FAIL\b') { return @("fail", $line) }
        if ($line -cmatch '^RESULT PASS\b') { $passLine = $line; continue }
        if ($line -cnotmatch '^(summary:|\d+ checks, )') { continue }
        $counts = @([regex]::Matches($line, '(\d+)(?: of \d+ checks)? fail') | ForEach-Object { [int]$_.Groups[1].Value })
        if (@($counts | Where-Object { $_ -gt 0 }).Count -gt 0) { return @("fail", $line) }
        if ($counts.Count -gt 0 -and $passLine -eq "") { $passLine = $line }
    }
    if ($passLine -ne "") { return @("pass", $passLine) }
    $failed = @($lines | Where-Object { $_ -cmatch '^FAIL\b' })
    if ($failed.Count -gt 0) { return @("fail", $failed[0]) }
    if ($source -cmatch '"(RWT PROBE )?(RESULT |summary: )|"%1 checks, ') { return @("unfinished", "") }
    return @("none", "")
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
    if ($MissionHook) {
        if (-not (Test-Path -LiteralPath $MissionHook -PathType Leaf)) { throw "Mission hook not found: $MissionHook" }
        $MissionHook = (Resolve-Path -LiteralPath $MissionHook).Path
    }
    if ($World -notmatch '^[A-Za-z0-9_]{1,64}$') { throw "-World must be a CfgWorlds name such as rtbf_tien_giang." }
    if ($World -ne "rtbf_tien_giang" -and $Mode -eq "catalog") { throw "-World does not work with -Mode catalog: the catalog sites are on Tien Giang." }
    $result.world = $World
    if ($Dedicated -and $PrepareOnly) { throw "-Dedicated and -PrepareOnly don't go together." }
    if ($Dedicated -and $Mode -notin @("import", "probe")) { throw "-Dedicated works with -Mode import or probe." }
    if ($ClientModPath) {
        if (-not $Dedicated) { throw "-ClientModPath needs -Dedicated." }
        if (-not (Test-Path -LiteralPath (Join-Path $ClientModPath "addons\rw_core.pbo"))) { throw "-ClientModPath has no addons\rw_core.pbo: $ClientModPath" }
        $ClientModPath = (Resolve-Path -LiteralPath $ClientModPath).Path.TrimEnd('\')
        $result.clientModPath = $ClientModPath
    }
    $result.dedicated = [bool]$Dedicated
    if (-not $PrepareOnly) {
        if (Get-Process arma3_x64 -ErrorAction SilentlyContinue) { throw "Arma 3 is already running. Close it first." }
        if (Get-Process arma3launcher -ErrorAction SilentlyContinue) {
            throw "The Arma 3 Launcher is open. Close it, because it can lock the build folder and interfere with the start."
        }
        $armaKey = Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Bohemia Interactive\arma 3' -ErrorAction SilentlyContinue
        if (-not $armaKey -or -not $armaKey.main) { throw "Arma 3 install not found in the registry. Start Arma 3 once from Steam." }
        $arma = $armaKey.main
        if ($Dedicated) {
            $serverExe = Join-Path $arma "arma3server_x64.exe"
            if (-not (Test-Path -LiteralPath $serverExe)) { throw "Dedicated server not found at $serverExe" }
            $mpMissions = Join-Path $arma "MPMissions"
            if (-not (Test-Path -LiteralPath $mpMissions)) { throw "MPMissions folder not found at $mpMissions" }
            $busy = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue
            $busyUdp = Get-NetUDPEndpoint -LocalPort $Port -ErrorAction SilentlyContinue
            if ($busy -or $busyUdp) { throw "Port $Port is in use, probably by another test server. Pick another -Port." }
        }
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
        Remove-Item -LiteralPath (Join-Path $mission "rwt\screenshots.txt") -ErrorAction SilentlyContinue
        if ($Screenshots) { [IO.File]::WriteAllText((Join-Path $mission "rwt\screenshots.txt"), "on", $utf8) }
        # Perf sampling lengthens the run: the baseline and settle, plus the longer visits and contact waits.
        $perfExtraSec = 0
        if ($PerfFile) {
            Copy-Item -LiteralPath $PerfFile -Destination (Join-Path $mission "rwt\perf.txt")
            $perfText = [IO.File]::ReadAllText($PerfFile)
            $perfValue = { param($key, $default) $m = [regex]::Match($perfText, '\[\s*"' + $key + '"\s*,\s*(\d+(?:\.\d+)?)\s*\]', 'IgnoreCase'); if ($m.Success) { [double]$m.Groups[1].Value } else { $default } }
            $contacts = 0
            if ($DirectivesFile) { $contacts = ([regex]::Matches([IO.File]::ReadAllText($DirectivesFile), '\[\s*"contact"\s*,')).Count }
            $importCount = ([regex]::Matches($importText, '\[\s*"id"\s*,')).Count
            $perfExtraSec = (& $perfValue "baseline" 0) + (& $perfValue "settle" 0) +
                $importCount * [math]::Max(0, (& $perfValue "dwell" 25) - 25) + $contacts * [math]::Max(0, (& $perfValue "contactDwell" 25) - 25)
        }
        # Each directive takes its own time on top of the visits (TEST_HARNESS.md section 7), and so do the pictures.
        $directiveSec = 0
        if ($DirectivesFile) {
            $slow = @{ contact = 25; die = 75; bag = 40; destroy = 3; kill = 3; complete = 3 }
            foreach ($d in [regex]::Matches([IO.File]::ReadAllText($DirectivesFile), '\[\s*"([A-Za-z]+)"\s*,')) {
                $verb = $d.Groups[1].Value.ToLower()
                if ($slow.ContainsKey($verb)) { $directiveSec += $slow[$verb] } else { $directiveSec += 20 }
            }
        }
        if ($Screenshots) { $directiveSec += 10 * ([regex]::Matches($importText, '\[\s*"id"\s*,')).Count }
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
    if ($Mode -eq "probe") {
        $probeText = [IO.File]::ReadAllText((Resolve-Path -LiteralPath $ProbeFile).Path, $utf8)
        if ($Dedicated) {
            # The server has no player of its own, so the probe's "player" becomes the connected test player RWT_tp
            # (fn_probeRun.sqf). Comments and strings are left alone.
            $probeText = [regex]::Replace($probeText, '/\*[\s\S]*?\*/|//[^\r\n]*|"(?:[^"]|"")*"|\bplayer\b',
                { param($m) if ($m.Value -eq "player") { "RWT_tp" } else { $m.Value } })
        }
        [IO.File]::WriteAllText((Join-Path $mission "rwt\probe.sqf"), $probeText, $utf8)
    }
    if ($Dedicated) {
        # The client joins straight into the first slot, and the run shuts the server down at the end (fn_endRun.sqf).
        [IO.File]::AppendAllText((Join-Path $mission "description.ext"), "`r`n// test-run.ps1 -Dedicated`r`nskipLobby = 1;`r`nbriefing = 0;`r`ndebriefing = 0;`r`n", $utf8)
        $serverPassword = "rwt" + (Get-Random -Minimum 100000 -Maximum 999999)
        $commandPassword = "rwtcmd" + (Get-Random -Minimum 100000 -Maximum 999999)
        [IO.File]::WriteAllText((Join-Path $mission "rwt\servercmd.txt"), $commandPassword, $utf8)
    }
    [IO.File]::WriteAllText((Join-Path $mission "rwt\autorun.txt"), $Mode, $utf8)
    # Logged as "RWT RUN ID <id>" before "RWT AUTO start", so one run can be cut out of a shared server RPT.
    [IO.File]::WriteAllText((Join-Path $mission "rwt\runid.txt"), $RunId, $utf8)
    # Last, so the hook sees the finished copy. Before the MPMissions copy of a -Dedicated run, so that copy has its changes.
    if ($MissionHook) {
        Write-Host "RWT HOOK start $MissionHook"
        # A native program's stderr would stop the script under ErrorActionPreference Stop, so it is relaxed here.
        $ErrorActionPreference = "Continue"
        if ($MissionHook -like "*.ps1") {
            $hookOut = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $MissionHook $mission 2>&1
        } else {
            $hookOut = & $MissionHook $mission 2>&1
        }
        $hookCode = $LASTEXITCODE
        $ErrorActionPreference = "Stop"
        foreach ($l in @($hookOut)) { if ($null -ne $l) { Write-Host "RWT HOOK out $l" } }
        $result.missionHook = [ordered]@{ path = $MissionHook; exitCode = $hookCode }
        if ($hookCode -ne 0) {
            Write-Host "RWT HOOK FAILED exit $hookCode"
            throw "Mission hook failed with exit code ${hookCode}: $MissionHook"
        }
        Write-Host "RWT HOOK done"
    }
    if ($PrepareOnly) {
        Write-Host "Prepared $mission"
        Finish 0 "prepared"
    }
    if ($TimeoutMin -le 0) {
        $TimeoutMin = switch ($Mode) { "import" { 10 + [math]::Ceiling(0.5 * $count) + [math]::Ceiling(($perfExtraSec + $directiveSec) / 60) } "mapindex" { 240 } "probe" { 60 } default { 45 } }
        # The server and client start and the client joins.
        if ($Dedicated) { $TimeoutMin += 5 }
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
    # The client's list: the same, with the RW_2 build swapped for -ClientModPath.
    $clientModArg = $modArg
    if ($ClientModPath) {
        $rwBuild = [IO.Path]::GetFullPath((Join-Path (Split-Path (Split-Path $toolsDir -Parent) -Parent) "Finished\RW_2")).TrimEnd('\')
        $clientMods = @($mods | ForEach-Object { if ($_.TrimEnd('\') -ieq $rwBuild) { $ClientModPath } else { $_ } })
        if ($clientMods -notcontains $ClientModPath) { throw "-ClientModPath: the preset has no $rwBuild to swap." }
        $clientModArg = (@($dlcs) + $clientMods) -join ";"
    }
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
$client = $null; $mpCopy = $null
# A probe's rejoin: "" until it asks, "closed" while no client may run, "open" once a new client may join.
$rejoin = ""; $joinPattern = "RWT (IMPORT|AUTO) TESTPLAYER ([^\r\n]*)"
if ($Dedicated) {
    # Fresh profile folders per run, so each RPT is unambiguous. The server writes its RPT into its -profiles folder.
    $serverProfiles = (New-Item -ItemType Directory -Path (Join-Path $runFolder "server") -Force).FullName
    $clientProfiles = (New-Item -ItemType Directory -Path (Join-Path $runFolder "client") -Force).FullName
    $rptFolder = $serverProfiles
    # The server only loads missions from MPMissions. The copy's suffix picks the world, as in single player.
    $missionName = "RWT_$RunId.$World"
    $mpCopy = Join-Path $mpMissions $missionName
    $serverCfg = Join-Path $runFolder "server.cfg"
    @"
hostname = "RW Test $RunId";
password = "$serverPassword";
passwordAdmin = "$commandPassword";
serverCommandPassword = "$commandPassword";
maxPlayers = 4;
persistent = 1;
verifySignatures = 0;
BattlEye = 0;
kickDuplicate = 0;
disableVoN = 1;
class Missions
{
    class RWTest
    {
        template = "$missionName";
        difficulty = "Custom";
    };
};
"@ | Set-Content -Path $serverCfg -Encoding ascii
    $clientArgs = @("-connect=127.0.0.1", "-port=$Port", "-password=$serverPassword", "-skipIntro", "-noSplash", "-window",
        "-world=empty", "-noPause", "-noPauseAudio", "`"-profiles=$clientProfiles`"", "-name=rwtclient", "`"-mod=$clientModArg`"")
}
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
# Moves the client's screenshots from this run into <run folder>\screenshots, so Arma's 250 MB screenshot folder limit
# is never reached. Shots land in the client's profile, or in Documents for some setups (there only rw_* names are
# taken). A file written in the last $settleSec seconds may still be open, so it waits for the next call. A shot
# already in the run folder under the same name keeps the newer copy.
function Move-Screenshots([int]$settleSec) {
    if (-not $clientProfiles) { return }
    $shotFolders = @($clientProfiles) + @(Get-ChildItem -LiteralPath ([Environment]::GetFolderPath("MyDocuments")) -Directory -Filter "Arma 3*" -ErrorAction SilentlyContinue | ForEach-Object FullName)
    $settled = (Get-Date).AddSeconds(-$settleSec)
    # -Include is ignored with -LiteralPath on Windows PowerShell 5.1, so each extension is its own -Filter.
    $found = @($(foreach ($folder in $shotFolders) { foreach ($ext in @("*.png", "*.jpg")) {
        Get-ChildItem -LiteralPath $folder -Filter $ext -File -Recurse -ErrorAction SilentlyContinue } }) |
        Where-Object { $_.LastWriteTime -ge [datetime]$result.startedAt -and $_.LastWriteTime -lt $settled -and
            ($_.FullName.StartsWith($clientProfiles) -or $_.Name -like "rw_*") })
    if ($found.Count -eq 0) { return }
    $dir = (New-Item -ItemType Directory -Path (Join-Path $runFolder "screenshots") -Force).FullName
    foreach ($s in $found) {
        try { Move-Item -LiteralPath $s.FullName -Destination (Join-Path $dir $s.Name) -Force -ErrorAction Stop }
        catch { Write-Host "Could not move screenshot $($s.FullName) yet: $($_.Exception.Message)" }
    }
}
# True when a warning box is blocking the client, so CLOSE should be clicked now. $text is the client's RPT so far and
# $state is kept between calls, with clicks = 0 at the start; the caller sets warns, clickedAt and clicks at a click.
# A mod config warning at client start ("No entry 'bin\config.bin/CfgWeapons/ItemInfo.scope'") opens the box, and it
# stops the join until someone clicks CLOSE; single player's -autotest suppresses it. Several warning lines make one box.
# The box comes up right after the client writes "sessionID:", and nothing follows that line until it is closed. Before that
# line the client is still loading and a click is wasted. In about half of the 319 client RPTs kept on 1 Jan 2027 no box
# came up in spite of the warnings and the client wrote on 1 to 3 s later, so the caller asks again after 5 s and clicks
# only when both answers are true. A client that never writes the line counts as blocked after 30 s without a new line.
# One click per box, because a client idling on the menu doesn't write either, and repeated clicks walked one into Game
# Options on a second PC (7 Dec 2026). A click can miss, for example when someone moves the mouse (the client of
# probe_trailpatrol_0937a waited 253 s), so it is repeated when 30 s later the RPT still has nothing new. At most 3.
function Test-WarningBox([string]$text, [hashtable]$state, [datetime]$now) {
    if ($text.Length -ne $state.length) { $state.length = $text.Length; $state.grewAt = $now }
    $warns = [regex]::Matches($text, "Warning Message:").Count
    if ($warns -eq 0 -or $state.clicks -ge 3) { return $false }
    # 25 and not 30, so a check that comes a moment early still counts.
    $quiet = ($now - $state.grewAt).TotalSeconds -ge 25
    if (-not $quiet -and $text -notmatch 'sessionID: [^\r\n]*\s*\z') { return $false }
    if ($state.clicks -eq 0 -or $warns -gt $state.warns) { return $true }
    return $state.grewAt -le $state.clickedAt -and ($now - $state.clickedAt).TotalSeconds -ge 25
}
# Clicks CLOSE on the client's modal warning box: it sits at the same share of the client area at any window size.
# Returns "" when it clicked, otherwise why it didn't.
function Close-ClientWarning($process) {
    if (-not ("RWTWin" -as [type])) {
        Add-Type @"
using System; using System.Runtime.InteropServices;
public class RWTWin {
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
    [DllImport("user32.dll")] public static extern void mouse_event(int f, int x, int y, int d, int e);
    [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, int f, int e);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
}
"@
    }
    $process.Refresh()
    $h = $process.MainWindowHandle
    if ($h -eq [IntPtr]::Zero) { return "the client has no window yet" }
    # Windows lets a background process take the foreground only right after a key event, so an Alt tap goes first.
    [RWTWin]::ShowWindow($h, 9) | Out-Null
    [RWTWin]::keybd_event(0x12, 0, 0, 0); [RWTWin]::keybd_event(0x12, 0, 2, 0)
    [RWTWin]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 500
    if ([RWTWin]::GetForegroundWindow() -ne $h) { return "couldn't bring the client window to the front" }
    $r = New-Object RWTWin+RECT
    [RWTWin]::GetClientRect($h, [ref]$r) | Out-Null
    $pt = New-Object RWTWin+POINT
    $pt.X = [int](($r.Right - $r.Left) * 0.33); $pt.Y = [int](($r.Bottom - $r.Top) * 0.455)
    [RWTWin]::ClientToScreen($h, [ref]$pt) | Out-Null
    # Someone using the mouse can pull the pointer off the button before the click, so it is put back a few times. Never
    # click unless it is on the button and the client is still in front, so nothing else on the desktop gets the click.
    $at = New-Object RWTWin+POINT
    for ($try = 0; $try -lt 5; $try++) {
        [RWTWin]::SetCursorPos($pt.X, $pt.Y) | Out-Null
        Start-Sleep -Milliseconds 150
        if ([RWTWin]::GetForegroundWindow() -ne $h) { return "the client window lost the front" }
        [RWTWin]::GetCursorPos([ref]$at) | Out-Null
        if ([math]::Abs($at.X - $pt.X) -le 3 -and [math]::Abs($at.Y - $pt.Y) -le 3) {
            [RWTWin]::mouse_event(2, 0, 0, 0, 0); Start-Sleep -Milliseconds 80; [RWTWin]::mouse_event(4, 0, 0, 0, 0)
            return ""
        }
    }
    return "the mouse is in use"
}
# A map scan keeps the game busy from the first seconds, so its start line can reach the RPT late.
if ($Mode -eq "mapindex" -and -not $PSBoundParameters.ContainsKey("StartTimeoutMin")) { $StartTimeoutMin = 20 }
try {
    if ($Dedicated) {
        Copy-Item -LiteralPath $mission -Destination $mpCopy -Recurse
        Write-Host "Starting the dedicated server on port $Port in $Mode mode with $($mods.Count) mods from preset '$Preset' (timeout $TimeoutMin min)..."
        $serverArgs = @("-port=$Port", "`"-config=$serverCfg`"", "`"-profiles=$serverProfiles`"", "-name=server", "-autoInit", "`"-mod=$modArg`"")
        $proc = Start-Process -FilePath $serverExe -ArgumentList ($serverArgs -join " ") -WorkingDirectory $arma -PassThru -WindowStyle Minimized
    } else {
        Write-Host "Starting Arma in $Mode mode with $($mods.Count) mods from preset '$Preset' (timeout $TimeoutMin min)..."
        $proc = Start-Process -FilePath (Join-Path $arma "arma3_x64.exe") -ArgumentList ($argList -join " ") -WorkingDirectory $arma -PassThru
    }
    $start = Get-Date; $started = $false; $printedProgress = 0
    while ($true) {
        Start-Sleep -Seconds 15
        # Arma stops saving screenshots once its folder holds 250 MB (about 54 shots, run 20261202_010157), so each
        # one is moved into the run folder as soon as it is written.
        if ($Dedicated -and $client) { Move-Screenshots 5 }
        $elapsed = ((Get-Date) - $start).TotalMinutes
        if (-not $rpt) {
            $rpt = Get-ChildItem -LiteralPath $rptFolder -Filter *.rpt -Recurse:$Dedicated -ErrorAction SilentlyContinue |
                Where-Object { $before -notcontains $_.FullName } |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
        }
        if ($rpt) { $read = Read-Rpt $rpt; if ($null -ne $read) { $text = $read } }
        if (-not $started -and $text -match "RWT (CHECK start|AUTO start)") { $started = $true; Write-Host "Mission running." }
        if ($text -match "RWT AUTO done") {
            $code = 0; $outcome = "finished"
            if ($Dedicated) {
                # The mission shuts the server down (fn_endRun.sqf); give it a minute to write its last lines.
                $proc.WaitForExit(60000) | Out-Null
                $read = Read-Rpt $rpt; if ($null -ne $read) { $text = $read }
            }
            break
        }
        # The probe asked for the client to leave. Its RPT is kept as client_first.rpt. The next client gets a profile
        # folder of its own, so its RPT and its warning box count from nothing.
        if ($Dedicated -and $Mode -eq "probe" -and $client -and $rejoin -eq "" -and $text -match "RWT PROBE REJOIN close") {
            Write-Host "The probe asked for the client to leave; closing it."
            if (-not $client.HasExited) {
                Stop-Process -Id $client.Id -Force -ErrorAction SilentlyContinue
                $client.WaitForExit(60000) | Out-Null
            }
            Move-Screenshots 0
            $firstRpt = Get-ChildItem -LiteralPath $clientProfiles -Filter *.rpt -Recurse -ErrorAction SilentlyContinue |
                Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
            if ($firstRpt) {
                $firstCopy = Join-Path $runFolder "client_first.rpt"
                Copy-Item -LiteralPath $firstRpt $firstCopy
                $result.firstClientRptPath = $firstCopy
                $result.firstClientScriptErrors = ([regex]::Matches([IO.File]::ReadAllText($firstCopy, $utf8), "Error in expression")).Count
            }
            $oldProfiles = $clientProfiles
            $clientProfiles = (New-Item -ItemType Directory -Path (Join-Path $runFolder "client2") -Force).FullName
            $clientArgs = @($clientArgs | ForEach-Object { $_.Replace("-profiles=$oldProfiles", "-profiles=$clientProfiles") })
            $client = $null; $rejoin = "closed"; $joinPattern = "RWT (PROBE) REJOIN joined ([^\r\n]*)"
            $script:joined = $false; $script:warningBox = @{ clicks = 0 }
        }
        if ($rejoin -eq "closed" -and $text -match "RWT PROBE REJOIN open") { $rejoin = "open" }
        # The server's mission waits for a player; the client is started once it says so. A normal window: a
        # minimized client fails to create its graphics device.
        if ($Dedicated -and -not $client -and $rejoin -ne "closed" -and ($text -match "WAITING for a BLUFOR player" -or ($started -and $elapsed -gt 3))) {
            Write-Host "Server mission is waiting for a player; starting the client."
            $client = Start-Process -FilePath (Join-Path $arma "arma3_x64.exe") -ArgumentList ($clientArgs -join " ") -WorkingDirectory $arma -PassThru
        }
        if ($Dedicated -and $client) {
            $client.Refresh()
            if (-not $script:joined -and -not $client.HasExited) {
                if ($null -eq $script:warningBox) { $script:warningBox = @{ clicks = 0 } }
                $cliRpt = Get-ChildItem -LiteralPath $clientProfiles -Filter *.rpt -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
                $cliText = if ($cliRpt) { Read-Rpt $cliRpt.FullName } else { $null }
                $boxUp = $cliText -and (Test-WarningBox $cliText $script:warningBox (Get-Date))
                if ($boxUp) {
                    Start-Sleep -Seconds 5
                    $cliText = Read-Rpt $cliRpt.FullName
                    $boxUp = $cliText -and (Test-WarningBox $cliText $script:warningBox (Get-Date))
                    if ($cliText -and -not $boxUp) { Write-Host "No client warning box: the client went on by itself." }
                }
                if ($boxUp) {
                    $notClicked = Close-ClientWarning $client
                    if ($notClicked -eq "") {
                        $script:warningBox.warns = [regex]::Matches($cliText, "Warning Message:").Count
                        $script:warningBox.clickedAt = Get-Date; $script:warningBox.clicks++
                        Write-Host "Clicked CLOSE on a client warning box ($($script:warningBox.warns) warning lines, click $($script:warningBox.clicks) of at most 3)."
                    } else { Write-Host "Client warning box: $notClicked, will retry." }
                }
            }
            if (-not $script:joined -and $text -match $joinPattern) { $script:joined = $true; Write-Host "Client joined as $($Matches[2])." }
            if ($client.HasExited) {
                $read = Read-Rpt $rpt; if ($null -ne $read) { $text = $read }
                if ($text -notmatch "RWT AUTO done") { $code = 3; $outcome = "client exited early"; break }
            }
        }
        $proc.Refresh()
        if ($proc.HasExited) {
            # Arma can write its last lines as it closes, after this pass read the RPT.
            if ($rpt) { $read = Read-Rpt $rpt; if ($null -ne $read) { $text = $read } }
            $exitWord = if ($Dedicated) { "server exited early" } else { "arma exited early" }
            if ($text -match "RWT AUTO done") { $code = 0; $outcome = "finished" } else { $code = 3; $outcome = $exitWord }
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
    # Only the processes this run started.
    if ($client -and -not $client.HasExited) { Stop-Process -Id $client.Id -Force -ErrorAction SilentlyContinue }
    if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
    if ($mpCopy -and (Test-Path -LiteralPath $mpCopy)) {
        Start-Sleep -Seconds 3
        Remove-Item -LiteralPath $mpCopy -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-Path -LiteralPath $mpCopy) { Write-Host "Could not remove $mpCopy; delete it by hand." }
    }
}

if ($Dedicated) {
    $result.clientJoined = [bool]$script:joined
    $clientRpt = Get-ChildItem -LiteralPath $clientProfiles -Filter *.rpt -Recurse -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
    if ($clientRpt) {
        $clientCopy = Join-Path $runFolder "client.rpt"
        Copy-Item -LiteralPath $clientRpt $clientCopy
        $result.clientRptPath = $clientCopy
        $result.clientScriptErrors = ([regex]::Matches([IO.File]::ReadAllText($clientCopy, $utf8), "Error in expression")).Count
    }
    # The last shots, which the run's checks had not moved yet. The client has closed, so none is still being written.
    Move-Screenshots 0
    $shotDir = Join-Path $runFolder "screenshots"
    $shots = @(if (Test-Path -LiteralPath $shotDir) { Get-ChildItem -LiteralPath $shotDir -File | Sort-Object Name })
    $result.screenshots = @($shots | ForEach-Object Name)
    Write-Host "Client joined: $($result.clientJoined). Client RPT: $(if ($clientRpt) { 'kept as client.rpt' } else { 'not found' }). Screenshots: $($shots.Count)."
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
    foreach ($mm in [regex]::Matches($text, '(?m)RWT DIRECTIVE (OK|WARN|FAIL) (\S+) (\S+) : ([^\r\n]*)')) {
        # WARN (only emplacecheck so far) counts as not ok, so it gives exit 1 like an instruction WARN.
        $directives += [ordered]@{ verb = $mm.Groups[2].Value; id = $mm.Groups[3].Value; ok = ($mm.Groups[1].Value -eq "OK"); warn = ($mm.Groups[1].Value -eq "WARN"); detail = $mm.Groups[4].Value }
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
    $verdict = Get-ProbeVerdict $probeLines $probeText
    $result.probeResult = $verdict[0]
    $result.probeSummary = $verdict[1]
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
    if ($Mode -eq "probe") { $problems = $problems -or $result.probeResult -in @("fail", "unfinished") }
    if ($problems) { $code = 1 }
    if ($Mode -eq "probe" -and $text -match "RWT PROBE no player connected") { $code = 3; $outcome = "no player connected" }
}
if ($Mode -eq "import") {
    Write-Host ("Import run {0}: {1} instructions, {2} script errors, export {3}." -f $outcome, @($result.instructions).Count, $result.scriptErrors, $(if ($result.exportOk) { "ok" } else { "missing" }))
}
if ($Mode -eq "mapindex") {
    $state = if ($result.mapIndexOk) { "written ($($result.mapIndexChars) characters)" } else { "missing" }
    Write-Host ("Map index run {0}: {1} script errors, map_index.txt {2}." -f $outcome, $result.scriptErrors, $state)
}
if ($Mode -eq "probe") {
    $state = switch ($result.probeResult) {
        "pass" { "PASS" } "fail" { "FAIL" } "unfinished" { "UNFINISHED, it never wrote its result" } default { "not given, this probe only logs facts (read probe.txt)" }
    }
    if ($result.probeSummary) { $state += " ($($result.probeSummary))" }
    Write-Host ("Probe run {0}: {1} script errors, result {2}." -f $outcome, $result.scriptErrors, $state)
}
Finish $code $outcome
