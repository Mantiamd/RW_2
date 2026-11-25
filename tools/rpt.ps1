# Summarizes an Arma 3 RPT log: script errors, engine warnings, RW Core warnings and RW Test mission lines (RWT).
# Defaults to the newest log in the default client log folder or the launcher's "Other Profiles" folder (used when
# the game starts with -profiles). Pass a dedicated server's -profiles folder or a single .rpt file with -Path.
# -ShowPass also lists passing spawns and health checks.
# Usage: powershell -ExecutionPolicy Bypass -File tools\rpt.ps1 [-Path <folder or .rpt>] [-ShowPass]

param(
    [string]$Path = "",
    [switch]$ShowPass
)

$ErrorActionPreference = "Stop"

$folders = if ($Path -eq "") {
    @((Join-Path $env:LOCALAPPDATA "Arma 3"), (Join-Path ([Environment]::GetFolderPath("MyDocuments")) "Arma 3 - Other Profiles"))
} elseif (Test-Path -LiteralPath $Path -PathType Container) {
    @($Path)
} else {
    @()
}

if ($folders.Count -gt 0) {
    $file = $folders | Where-Object { Test-Path -LiteralPath $_ } |
        ForEach-Object { Get-ChildItem -LiteralPath $_ -Filter *.rpt } |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $file) { throw "No .rpt files in $($folders -join ' or ')" }
} else {
    $file = Get-Item -LiteralPath $Path
}

$lines = @(Get-Content -LiteralPath $file.FullName)

# diag_log of a string writes it wrapped in double quotes, so those are stripped too.
function Remove-Timestamp([string]$line) { ($line -replace '^\s*\d{1,2}:\d{2}:\d{2}(\.\d+)?\s', '') -replace '^"(.*)"$', '$1' }

function Add-Count($table, [string]$key, $detail) {
    if ($table.Contains($key)) { $table[$key].Count++ } else { $table[$key] = [pscustomobject]@{ Count = 1; Detail = $detail } }
}

$errors = [ordered]@{}
$engineWarnings = [ordered]@{}
$rwWarnings = [ordered]@{}
$testLines = New-Object System.Collections.Generic.List[string]
$passCount = 0

for ($i = 0; $i -lt $lines.Count; $i++) {
    $line = Remove-Timestamp $lines[$i]

    if ($line -like 'Error in expression*') {
        # The quoted code in an error block can span several untimestamped lines, so scan ahead for the parts.
        $message = $null; $position = $null; $location = $null
        $end = [Math]::Min($i + 40, $lines.Count - 1)
        $j = $i + 1
        while ($j -le $end) {
            $next = (Remove-Timestamp $lines[$j]).Trim()
            if ($next -like 'Error in expression*') { $j--; break }
            if (-not $position -and $next -like 'Error position:*') { $position = $next }
            elseif (-not $message -and $next -match '^Error ') { $message = $next }
            elseif ($next -match '^File .+, line \d+') { $location = $next; break }
            $j++
        }
        $i = [Math]::Min($j, $end)
        if (-not $message) { $message = "Error (no message)" }
        if ($position -and $position.Length -gt 140) { $position = $position.Substring(0, 140) + "..." }
        Add-Count $errors "$message | $location" ([pscustomobject]@{ Message = $message; Location = $location; Position = $position })
    }
    elseif ($line -like 'Warning Message:*') { Add-Count $engineWarnings $line $null }
    elseif ($line -like 'RW Core:*') { Add-Count $rwWarnings $line $null }
    elseif ($line -like 'RWT *') {
        # Written by the RW Test mission (missions\RW_Test.rtbf_tien_giang): spawns, health checks, marks, reports.
        # Export and map index chunks and perf samples are data for the runner, not findings, so they are left out.
        if ($line -like 'RWT EXPORT line *' -or $line -like 'RWT MAPINDEX line *') { continue }
        if ($line -like 'RWT PERF *' -and $line -notlike 'RWT PERF ERROR*') { continue }
        if ($line -like 'RWT PASS*' -or $line -like 'RWT CHECK PASS*') {
            $passCount++
            if ($ShowPass) { $testLines.Add($line) }
        } else {
            $testLines.Add($line)
        }
    }
}

Write-Host "Log: $($file.FullName)"
Write-Host "Last written: $($file.LastWriteTime)"
Write-Host ""

Write-Host "== Script errors ($($errors.Count) unique) =="
foreach ($entry in $errors.Values) {
    Write-Host "[$($entry.Count)x] $($entry.Detail.Message)"
    if ($entry.Detail.Location) { Write-Host "      $($entry.Detail.Location)" }
    if ($entry.Detail.Position) { Write-Host "      $($entry.Detail.Position)" }
}
Write-Host ""

Write-Host "== RW Core warnings ($($rwWarnings.Count) unique) =="
foreach ($key in $rwWarnings.Keys) { Write-Host "[$($rwWarnings[$key].Count)x] $key" }
Write-Host ""

Write-Host "== Engine warnings ($($engineWarnings.Count) unique) =="
foreach ($key in $engineWarnings.Keys) { Write-Host "[$($engineWarnings[$key].Count)x] $key" }
Write-Host ""

$passNote = if ($ShowPass) { "" } else { ", listed with -ShowPass" }
Write-Host "== RW Test mission ($passCount passed$passNote) =="
foreach ($line in $testLines) { Write-Host $line }
