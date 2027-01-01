# RW_2 test harness: import mode contract

This is the contract between RW_2's unattended runner (`tools/test-run.ps1 -Mode import`) and programs that drive it,
such as the Recondo Wars Backend Manager (RWBM) E2E driver. The driver writes an `rw_import.txt`, the runner plays it
in Arma, and the driver reads back `results.json` and `rw_export.txt`. Line formats, exit codes and file shapes below are
stable. Anything marked **not yet** is planned but not built.

## 1. Invocation

```
powershell -ExecutionPolicy Bypass -File "<RW_2>\tools\test-run.ps1" -Mode import -ImportFile <path>
    [-DirectivesFile <path>] [-PerfFile <path>] [-MissionHook <path>] [-RunId <id>] [-NoBuild] [-Preset RW2_testing]
    [-World <name>] [-Dedicated [-Port 2422] [-ClientModPath <folder>]] [-Screenshots] [-StartTimeoutMin 6] [-TimeoutMin <n>]
```

- `-ImportFile`: an `rw_import.txt` anywhere. It is copied, never edited in place.
- `-DirectivesFile`: optional, see section 6.
- `-PerfFile`: optional, see section 10. Also works with `-PrepareOnly`.
- `-MissionHook`: optional. A script run on the mission copy after the runner has finished it (import, directives,
  campaign ID, flags) and before anything launches or is copied to MPMissions. Its only argument is the copy's folder.
  A `.ps1` runs in Windows PowerShell; anything else runs as given. It may change the copy, for example install a replay
  recorder. Its output is echoed as `RWT HOOK out <line>` between `RWT HOOK start <path>` and `RWT HOOK done`. A
  non-zero exit prints `RWT HOOK FAILED exit <code>` and stops the run with exit 4. `results.json` gets
  `missionHook: {path, exitCode}`. Works with every mode and with `-PrepareOnly`.
- `-RunId`: `[A-Za-z0-9_-]{1,64}`. Default `yyyyMMdd_HHmmss`. A run folder that already exists is refused (exit 4).
- `-World`: play on another map than the import header's `map`.
- `-Dedicated`: play on a local dedicated server with a local client instead of in single player, see section 9.
- `-Screenshots`: a picture of what each instruction spawned, see section 9.
- `-NoBuild`: skip `tools\build.ps1`. Use it only when `Finished\RW_2` matches the RW_2 code you mean to test.
- `-TimeoutMin`: default `10 + ceil(0.5 * instructions)`, plus the extra time a `-PerfFile` asks for (section 10), the time each directive takes (section 7) and 10 seconds an instruction with `-Screenshots`.
- `-Mode catalog` (the default) is the RW Test catalog tour. It writes `results.json` and `arma.rpt` too, but no
  IMPORT/EXPORT lines.

Before a run: Steam running, the Arma 3 Launcher closed, Arma not running (exit 4 otherwise). One run at a time. Nobody
touches the Arma window during the run: pausing the game and leaving the mission ends it early (exit 3).

Check an import offline first, with no game:

```
python "<RW_2>\tools\static_check.py" --import <path>
```

Exit 0 when nothing FAILs, 1 otherwise. On top of the normal import checks (parses, every type has a handler, unique
ids, grids on the map), it fails ids that are empty or contain whitespace and a missing or bad header `campaignId` or
`cycle`. It warns about instructions with no grid to visit.

## 2. What the runner does

1. Creates `%TEMP%\RW_test_run\<RunId>\` (the run folder).
2. Copies `missions\RW_Test.rtbf_tien_giang` into it as `RW_Test.<map>`, where `<map>` is the import header's `map`
   (or `-World` when given), so the import plays on its own map; that map's mod must be in the preset. Puts the
   import in the copy as `rw_import.txt`, and the
   directives (if any) as `rwt\directives.txt`, and the perf settings (if any) as `rwt\perf.txt`.
3. Sets the copy's RW Core module Campaign ID to the import header's `campaignId`, so Campaign Core accepts the import.
4. Writes the flag `rwt\autorun.txt` (content `import`) in the copy, builds unless `-NoBuild`, and starts Arma single
   player with `-autotest` on the copy (with `-Dedicated`, a server and a client, section 9).
5. Watches the RPT. Stops at `RWT AUTO done`, when Arma exits, or at a timeout. Then writes the outputs (section 5).

Nothing is written inside RW_2, apart from the build output in `Finished\RW_2`.

## 3. RPT lines

The RPT is the source of truth. All lines are written with `diag_log text`, so they are unquoted, after the RPT's own
time prefix. Fields are separated by single spaces, and ids never contain whitespace.

```
RWT AUTO start at <s> s
RWT IMPORT LOADED <campaignId> <cycle> <n> instructions
RWT IMPORT ERROR _import - : <message>
RWT IMPORT BEGIN <id> <type> (<i> of <n>) at grid <grid>
RWT IMPORT PASS <id> <type> : <detail>
RWT IMPORT WARN <id> <type> : <source>: <warning> [|| <source>: <warning> ...]
RWT IMPORT ERROR <id> <type> : <message>
RWT IMPORT SKIP <id> <type> : <reason>
RWT IMPORT GLOBALWARN : <source>: <warning>
RWT DIRECTIVE OK <verb> <target> : <detail>
RWT DIRECTIVE FAIL <verb> <target> : <reason>
RWT DIRECTIVE WARN emplacecheck <target> : <kept> of <n> placed munition(s) still in place before the export; gone: <class> at <grid> at <s> s (<d> s after placement)[, ...]
RWT IMPORT summary: <pass> pass, <warn> warn, <error> error, <skip> skip
RWT EXPORT begin 1 <chars>
RWT EXPORT line 1 <part> <text>
RWT EXPORT end <chars>
RWT AUTO done at <s> s
```

- `IMPORT ERROR _import`: Campaign Core rejected the whole file (bad header, wrong campaign ID, parse error). The
  message carries Campaign Core's warnings. No instructions are visited, and the summary and export still follow.
- Visits: each instruction is visited at its anchor: `grid`, else `startGrid`, else the first of `sites` (a grid or
  `[grid, dir, class]`), all at the top level of the instruction. The player stands about 30 m from the anchor, on
  safe ground, for 25 seconds, and can't be hurt. An instruction with no valid 8-digit anchor is `SKIP`ped. An id that
  is empty or contains whitespace is an `ERROR`. Route points (`waypointGrids` and the like) are **not yet** visited.
- `BEGIN` lines appear live. The `PASS`/`WARN`/`ERROR`/`SKIP` lines, exactly one per instruction, are all written
  after the tour, so a late warning that names an id can still be attributed to it.
- Warning attribution: a warning whose text contains `'<id>'` or ` <id> ` goes to that id. Otherwise it goes to the
  instruction being visited when it was raised. Anything else (including warnings raised while the import loaded that
  name no id) is a `GLOBALWARN`.
- `<source>` is a heuristic: the text before the first ` '` in the warning (for example `Logistics Route`), else `RW`.
- `PASS` detail is free text (currently `<n> AI within 1500 m, fps <n>`). Don't parse it.
- Export: built by the same function as `#rwexport` (`fn_exportBuild`), after the tour and the directives. It is a
  single line, `str` of `[["header", [...]], ["rwVersion", "<version>"], ["results", [[id, [[key, value], ...]], ...]]]`, with strings in SQF form
  (`""` doubling). It is logged in parts of 900 characters. Rebuild it by concatenating the `<text>` of every
  `line 1 <part>` in order, verbatim including leading spaces, and check the length against `<chars>`. `<chars>`
  counts UTF-16 code units (JS `String.length`, .NET `String.Length`). Vietnamese letters are all in the BMP, so this
  equals the number of characters.
- The RPT of an import run also holds `RW EXPORT begin/line/end` blocks. Campaign Core writes these in every mission
  (see the export section of `docs/USER_GUIDE.md`), and one may follow the `RWT EXPORT` block when the mission ends.
  The runner reads only `RWT EXPORT`, so match that prefix exactly.

## 4. Exit codes

| Code | Meaning |
| --- | --- |
| 0 | Finished. No script errors, the import loaded, the export was rebuilt, and every instruction is PASS or SKIP with no directive FAIL. |
| 1 | Finished, but with script errors, an IMPORT ERROR, a WARN, a DIRECTIVE FAIL, or no usable export. A probe run also gives 1 when a check failed or the probe never wrote its result (`probeResult` in section 5). |
| 2 | The mission did not start within `-StartTimeoutMin`. |
| 3 | Arma exited before `RWT AUTO done`, or the run hit `-TimeoutMin`. |
| 4 | Setup error: bad arguments or RunId, file not found, preset or mods missing, Arma or its launcher already running, build failed, mission hook failed. |

Script errors are counted as `Error in expression` anywhere in the RPT, so other mods' errors count too. The last line
of stdout is always `RWT RUN FOLDER <absolute path>`, for every exit code, once the run folder exists.

## 5. Output files in the run folder

- `results.json`: always written, even after a failure, with whatever was known by then.
- `rw_export.txt`: written only when `RWT EXPORT end` was seen and the length matched. UTF-8 without BOM, one line.
- `arma.rpt`: a copy of the RPT.
- `RW_Test.<map>\`: the run copy of the mission, kept for inspection. The RW Test hub and its Eden Home Base stay at
  their Tien Giang coordinates on other maps.
- `autotest.cfg`: the Arma autotest file used to start the mission.

`results.json`:

```json
{
  "runId": "20261123_140000",
  "mode": "import",
  "world": "rtbf_tien_giang",
  "dedicated": false,
  "exitCode": 0,
  "outcome": "finished | arma exited early | timed out | did not start | setup error",
  "campaignId": "RW_E2E_20261123_181_4ZU",
  "cycle": 1,
  "loaded": true,
  "instructions": [
    { "id": "destroy_1_1", "type": "destroy", "status": "PASS|WARN|ERROR|SKIP", "warnings": ["Destroy: ..."], "detail": "..." }
  ],
  "globalWarnings": ["RW: ..."],
  "directives": [ { "verb": "kill", "id": "footPatrol_1_1", "ok": false, "warn": false, "detail": "..." } ],
  "scriptErrors": 0,
  "exportChars": 12345,
  "exportOk": true,
  "rptPath": "C:\\...\\arma.rpt",
  "startedAt": "2026-11-23T14:00:00-05:00",
  "durationSec": 480,
  "setupError": ""
}
```

`campaignId` and `cycle` are read from the import header by the runner. `warnings` holds the `<source>: <warning>`
items of a WARN line, and `detail` is everything after ` : `. With `-PerfFile` it also holds `perfLines` (how many
`RWT PERF` sample lines the RPT has; the lines themselves stay in `arma.rpt`) and `perfErrors` (the messages of any
`RWT PERF ERROR` lines, which also make the run exit 1).

A probe run adds `probeResult` and `probeSummary`, the line the result was read from:

| `probeResult` | Meaning | Exit code |
| --- | --- | --- |
| `pass` | The probe wrote a result and nothing failed. | 0, or 1 with script errors |
| `fail` | `RESULT FAIL`, failed checks in the summary, or a `FAIL` line and no result. | 1 |
| `unfinished` | The probe writes a result at its end, but this run has none. | 1 |
| `none` | The probe writes no result. Many older ones only log facts, so read `probe.txt`. | 0, or 1 with script errors |

A run that exits 2, 3 or 4 keeps that code. For the runner to read its result, a new probe ends with
`RWT PROBE summary: <failed> of <total> checks failed` and `RWT PROBE RESULT PASS` or `RWT PROBE RESULT FAIL`.

## 6. Directives

`parseSimpleArray` text, an array of `[verb, target]` pairs. Verbs are not case-sensitive.

```
[["destroy","destroy_1_1"],["kill","footPatrol_1_2"],["complete","photograph_1_3"],["contact","12345678"]]
```

| Verb | Target | Effect | OK when the instruction's export result shows |
| --- | --- | --- | --- |
| destroy | instruction id | Sets damage 1 on every living non-man object tagged with that id's objective (Destroy and Destroy Comms targets, the POO Site gun, Mobile Mortar weapons). The objective's own Killed handler completes it. | `status` `destroyed` (or `eliminated`) |
| kill | instruction id | Sets damage 1 on every living AI unit tagged with that id (patrols, tracker, ambushes, camp, convoy, boat route, QRF, reinforcements, Static Defense crews, objective defenders, captives). Each system's own Killed handler counts the losses. | `kia` >= units killed, or `status` `wiped`/`failed`/`eliminated` |
| complete | instruction id | Finds the objective and calls RW's shared completion (`RW_fnc_objectiveComplete`). It first sets the fields the player's own steps would set: `photoTaken`/`photoTakenBy`/`photoTakenAt` (Photograph), `boxFound` (SR-71), pole state `retrieved` (Wiretap). It does not hand out or turn in items. | `status` equal to the type's completed state (for example `photographed`, `retrieved`, `captured`, `rescued`) |
| contact | 8- or 10-digit grid | Moves the player next to the grid and reveals them to every OPFOR group within 800 m, then waits 25 s (or `contactDwell`, section 10). Use it to trigger Mounted QRF and Reinforcements. | at least one OPFOR group was within 800 m |
| emplace | 8- or 10-digit grid | Moves the player near the grid. On the player's own machine, places a claymore on a Command trigger (linked to the player's clacker, which is added if missing) and an APERS pressure-plate mine through `ace_explosives_fnc_placeExplosive`, so RW Emplaced Munitions records them as player-placed. Each placement logs `RWT EMPLACE ...`. | two new tracked munitions, and the claymore has an owner. The export's `emplaced` row carries them to the next import. |
| sensor | 8- or 10-digit grid | Moves the player near the grid. From the player's own machine, plants a Glass MINISID, a relay MINISID and a second MINISID with the same `GLS_sensorCreate` server event Glass's Plant action sends (`fn_sensor.sqf`), then, standing beside it, recovers the second MINISID with Glass's `GLS_sensorRecover` event. Each plant logs `RWT SENSOR ...`. Needs Glass and the Sensor System module. | three new recorded sensors; the other two are in the export's `sensors` list with `plantedBy` the test player; the recovered one is not, and is in `removed` with `how` `recovered` and `by` the test player; Glass registered both; Glass's sensor loop is off. The two carry to the next import's `sensorSystem` section. |
| die | 8- or 10-digit grid | Multiplayer only (`-Dedicated`); FAILs at once in single player, where the death would end the mission. Moves the player near the grid and kills him there, with his protection taken off first. FAILs without killing when that spot is inside a Home Base's exclusion area. Waits up to 60 s for his respawn, protects the new unit and logs `RWT IMPORT TESTPLAYER <name> (<callsign>) again after the die directive`, so the next move does not log `TESTPLAYER DIED`. Needs the Remains module (RW_Test places one). | he respawned; the Remains module tracks his old body as a `body` row within 5 m of where he died; the export's `remains` list has that row. The detail gives its id and grid. The row carries to the next import's `remains` section. |
| bag | the grid of an earlier `die`, or `-` for the last one | Multiplayer only. Moves the player beside that body and, from his own machine, puts it in an ACE body bag where it lies (`ace_medical_treatment_fnc_placeInBodyBagOrGrave`, as the ACE action does). Waits up to 30 s for ACE to delete the corpse. | the corpse is gone; the row is now a `bag` with the same id, on an `ACE_bodyBagObject` that carries the id; the export row says `bag`; nothing in `removed`. |
| ron | 8- or 10-digit grid | Moves the player near the grid, makes them their group's leader, and from their own machine sends the same request as the ACE action "RON Here?" > "Are You Sure? YES" (`RW_fnc_roTake`). Needs the RON System module. | the player has a RON save within 5 m of where they stand, and the export's `ron` result has their row. That row carries to the next import's `ron` section. |
| ronmove | `-`, or the grid the RON was set at (only reported) | Day 2: makes the player their group's leader and sends "Move Team to RON?" > "Yes, move team to RON" (`RW_fnc_roMove`). FAILs at once when the import carried no RON save for the player. | the player is within 5 m of the saved spot, wearing the saved loadout (the live one compared after the same ACRE filter the save went through), and the save is used up. |

When they run:

- `destroy`, `kill` and `complete` run right after their instruction's 25-second visit, while the player is still there,
  so trigger-spawned systems exist. Several directives for one id run in file order.
- `contact`, `emplace`, `sensor`, `die`, `bag`, `ron` and `ronmove` directives run after the whole tour, in file order. Put `ron` last on day 1,
  since it leaves the player standing at the RON. Put `die` before `emplace` and `ron`: the respawned player has the
  respawn loadout, so he may no longer hold the clacker the claymore's owner is read from, or the gear a RON saves.
  Put each `bag` after its `die`.
- Each `emplace` target gets a second line just before the export, `emplacecheck`: every munition it placed is
  watched once a second until then. `RWT DIRECTIVE OK emplacecheck <target> : 2 of 2 placed munition(s) still in place
  before the export` when all are there; `RWT DIRECTIVE WARN emplacecheck <target> : 1 of 2 ...; gone: <class> at
  <grid> at <s> s (<d> s after placement)` when one went off or was deleted (the second is the first check that found
  it gone, in mission time). A WARN is `ok: false, warn: true` in `results.json` and gives exit 1. No line when the
  emplace directive placed nothing.
- On the next day's import, `RWT IMPORT EMPLACED <n> munition(s) in place at load: ...` lists what Emplaced Munitions
  put back (class, trigger, grid, owner, armed), whether or not its debug is on.
- On the next day's import, `RWT IMPORT SENSORS <n> sensor(s) in place at load: ...` lists what Sensor System put
  back (id, type, grid, planted date and time, planter, and whether Glass registered it) and whether Glass's loop is off.
- On the next day's import, `RWT IMPORT REMAINS <n> body/bag(s) in place at load: <id> <kind> <class> at <grid>[ dead
  <true|false>], ...` lists what the Remains module put back (the `dead` part only for bodies). A row it could not
  create shows as `<id> <kind> <class> not placed (row kept at grid <grid>)` and is not counted in `<n>`. The line
  follows `RWT IMPORT SENSORS` and waits up to 30 s for the module; `RWT IMPORT REMAINS - : the Remains module was
  not ready after 30 s` when it never got there.
- A directive whose id was never visited (not in the import, SKIPped, or the import was rejected) logs
  `FAIL <verb> <target> : no visited instruction has this id`.
- Something that only spawns on detection (for example Static Defense with spawn mode `detected`) has nothing to act on
  during a quiet visit. Put a `contact` on its grid first, then target it in a later run, or expect a FAIL.

Every directive logs exactly one `RWT DIRECTIVE OK|FAIL <verb> <target> : <detail>` line (plus `emplacecheck`, above), live, after it has been
checked against the export result. The detail is free text (counts and the export values it checked).

Scripted outcomes test the export and the next-day carry-over, not whether the in-game way to each outcome works.
`completedBy` is the test player's group callsign.

## 7. Timing

About 3 minutes to start, then 25 seconds per instruction visited, plus about 3 seconds per destroy, kill or complete
directive and 25 seconds per contact, about 20 to 75 seconds per die (most of it the respawn) and 15 to 40
seconds per bag. A 9-instruction import takes about 7 minutes.

## 8. What a run shows without directives

- Mounted QRF and Reinforcements need contact, so without a `contact` directive they only show that they loaded.
- Photograph, Soil Sample and Wiretap need a player action, so without `complete` they stay pending.
- Nothing is attacked, so kia, destroyed and completed results stay at their starting values.

## 9. Dedicated server

RW_2 is played on dedicated servers, so tests are too: pass `-Dedicated` for import and probe runs (see "A local
dedicated server" below). Without it the runner still plays in single player, as sections 1 to 5 describe, where some
directives (`die`, `bag`) can't work. The same run can also be prepared for another server, such as the user's rented
one. **Do that only when the user asks for it.**

### Preparing the mission

```
powershell -ExecutionPolicy Bypass -File "<RW_2>\tools\test-run.ps1" -Mode import -PrepareOnly -ImportFile <path>
    [-DirectivesFile <path>] [-RunId <id>]
```

`-PrepareOnly` does steps 1 to 4 of section 2 (the run folder, the mission copy with the import, directives, campaign ID
and flag) and also writes the RunId to `rwt\runid.txt` in the copy. It then prints `RWT RUN FOLDER <path>` and exits
0, or 4 on a setup error. It doesn't look for Arma, the launcher or a preset, and it never builds. `results.json` holds
`outcome: "prepared"`.

The mission copy is `<run folder>\RW_Test.<map>\`. Upload it to the server's `mpmissions` unpacked, under any name
ending in `.<map>`, and load it (for example with RCon `#mission <name>`). It is a co-op mission
with four playable BLUFOR slots.

The server plays the mission with **its own** copy of the RW_2 mod. `-PrepareOnly` doesn't build or upload the mod, so
the server's RW_2 has to match the code under test.

### What happens on the server

- The run starts from `initServer.sqf` on the server, like in single player, and every line goes to the server's RPT.
- `RWT RUN ID <runId>` is logged just before `RWT AUTO start`. A server RPT holds many runs and other mods' lines, so
  take everything from that line onwards.
- The test player is the first living BLUFOR player to connect. The run logs
  `RWT IMPORT WAITING for a BLUFOR player to connect (up to 600 s)`, then
  `RWT IMPORT TESTPLAYER <name> (<group callsign>)`. If nobody joins within 600 seconds, it logs
  `RWT IMPORT ERROR _import - : no player connected` and goes straight to the summary, the export and `RWT AUTO done`.
- **Someone has to be connected in a BLUFOR slot.** Many RW systems react only to real players, so an AI stand-in
  would leave them silent. The test player is moved to each site, can't be hurt, and is revealed to OPFOR by
  `contact`, so they shouldn't be playing during the run. `completedBy` and `photoTakenBy` are their group's callsign.
- Every stand-off (visits, `contact`, `emplace`) is on dry ground inside the map: no more than 0.5 m below sea level,
  searched out to 600 m. When there is none, a visit logs `RWT IMPORT STANDOFF <id> : ...` and the player stands at
  the grid itself.
- Before each move the runner checks that the test player is alive. If he died (drowning gets past the god mode), it
  logs `RWT IMPORT TESTPLAYER DIED <id> : ...`, naming the visit before the death, then waits up to 60 seconds for
  the respawn, protects the new unit and logs `RWT IMPORT TESTPLAYER <name> (<callsign>) again after a respawn`. The
  visits before the death are good; treat the rest with care.
- The visits, directives, warning attribution, `RWT IMPORT` and `RWT DIRECTIVE` lines and the export lines are the
  same as in sections 3 and 6. The export is built from the server's own results.
- After `RWT AUTO done`, the mission ends for everyone (`BIS_fnc_endMissionServer`) and the server goes back to its
  mission list.
- Nothing writes `results.json` or `rw_export.txt` on the server. Whoever reads the RPT builds them from the lines, in
  the same way as `test-run.ps1` does.

Timing is the same as in single player, plus the time the server takes to load the mission and the wait for the test
player.

### A local dedicated server (`-Dedicated`)

```
powershell -ExecutionPolicy Bypass -File "<RW_2>\tools\test-run.ps1" -Mode import|probe -Dedicated [-Port 2422] ...
```

Plays an import or probe run on this PC's `arma3server_x64.exe`, with a local client as the test player:

- The mission copy goes into `Arma 3\MPMissions\RWT_<RunId>.<world>` for the run and is removed afterwards. Its
  `description.ext` gets `skipLobby = 1`, so the client goes straight into the first BLUFOR slot, and
  `rwt\servercmd.txt` holds the server's command password, so the mission shuts the server down after
  `RWT AUTO done` (`fn_endRun.sqf`).
- `server.cfg` and fresh `server\` and `client\` profile folders are written into the run folder. The server uses the
  same mods as single player (the preset, including RW_2 from `Finished\RW_2`), on port `-Port` (default 2422; other
  sessions on this PC use 2402 and 2412). A port in use is a setup error.
- Once the server's RPT says it is waiting for a BLUFOR player, the client starts (`-connect=127.0.0.1`) in a normal
  window on the user's screen; a minimized client fails to create its graphics device. If the client exits before
  the run ends, the outcome is `client exited early` (exit 3).
- `arma.rpt` is the server's RPT. `client.rpt` is the client's, and `results.json` adds `dedicated`, `clientJoined`,
  `clientRptPath`, `clientScriptErrors` and `screenshots`. Screenshots the client took are moved to `screenshots\`
  within about 15 seconds of each one, so the client never reaches Arma's 250 MB screenshot folder limit.
- Import runs with `-Screenshots`: at the end of each instruction's visit, before its directives, the client takes
  one picture of what that instruction spawned: its tagged units and vehicles; for an objective with neither, its
  tagged objects; for a system that tags nothing (traffic, ambushes, ambience), the untagged AI and crewed vehicles
  within 150 m of its grid; with none of those either (skipped, or spawning later on detection or as a convoy comes
  into range), the site itself. Every instruction with a grid gets a picture. It frames the densest group
  (everything within 25 m of the thing with most neighbours). It tries eight bearings from the test player's side on
  a low ring (15 to 30 m off, 3 m up, 5 m with a vehicle), then on a high ring (10 to 18 m off, 8 m up, 10 m with a
  vehicle, looking down). A spot is clear when no surface and no tree or bush is near its line to the group; trees
  and bushes are counted from the terrain objects, because leaves are mostly missing from the view geometry. It uses
  the first clear spot, else the one with the fewest trees and bushes in the way. Night vision at night. The files
  are `rw_shot_<nn>_<id>.png`, numbered in the order taken. Each logs `RWT SHOT <id> <type> : <file>, showing <its
  own | untagged AI within 150 m of the site | the site only, ...>; <n> unit(s), <n> vehicle(s), <n> object(s);
  framed <n> of them, spread <m> m, <low|high> camera <m> m out and <m> m up, clear view | no clear view (<n> tree(s)
  or bush(es) in the way, first surface hit <m> m out | no surface hit)`. It adds about 4 s per instruction.
- Probe mode: `fn_probeRun.sqf` waits for the client the same way and calls it `RWT_tp` (the local player in single
  player). It makes the test player captive and unhurt on its own machine. The runner rewrites `player` in the probe
  to `RWT_tp` (outside comments and strings), so a probe written for single player runs too; work that needs the
  player's machine (a camera, screenshots, ACE actions) has to be sent there with `remoteExec`.
- `-ClientModPath <folder>` gives the client a different RW_2 build from the server, which keeps `Finished\RW_2`. The
  folder needs `addons\rw_core.pbo`. Make one with `tools\build.ps1 -Root <source tree> -Out <folder>`, for example
  from a git worktree of an older commit. The local server has `verifySignatures = 0`, so the build needs no key.
  `results.json` adds `clientModPath`. Used by `tools\probes\versioncheck.sqf`, the RW_2 version check probe.
- Late joiners: a probe can have the client leave and join the running mission again. It logs `RWT PROBE REJOIN close`,
  and the runner closes the client and keeps its RPT as `client_first.rpt`. The probe waits until `allPlayers` is empty
  (the server can take a minute or two to notice), then logs `RWT PROBE REJOIN open`, and the runner starts a new
  client. Once that one is in, the probe sets `RWT_tp` to its unit and logs `RWT PROBE REJOIN joined <name>`. Only one
  client runs at a time, and a run can do this once. `client.rpt` and `clientScriptErrors` are then the second
  client's, and `results.json` adds `firstClientRptPath` and `firstClientScriptErrors`. `clientJoined` is true only if
  the second client got in. Used by `tools\probes\latejoin.sqf`.
- The runner adds 5 minutes to the default timeout for the server and client to start.

## 10. Performance samples

`-PerfFile <path>` adds load figures to an import run, to see which systems load the server when they spawn and while
they run. Without it nothing changes. The file is copied into the mission copy as `rwt\perf.txt` (with `-PrepareOnly`
too). It is `parseSimpleArray` text of `[key, number]` pairs, keys not case-sensitive, any of them left out:

```
[["dwell",60],["sample",5],["baseline",60],["contactDwell",120],["settle",120]]
```

| Key | Default | Meaning |
| --- | --- | --- |
| `dwell` | 25 | Seconds at each instruction's visit. |
| `sample` | 5 | Seconds between `sample` lines (at least 1). |
| `baseline` | 0 | Seconds of `baseline` lines after `RWT IMPORT LOADED`, before the first visit, with the player at the start. |
| `contactDwell` | 25 | Seconds each `contact` directive waits, so the waves have time to arrive. |
| `settle` | 0 | Seconds of `settle` lines after the last contact, with the player where the tour ended. |

The runner adds the extra time to its default `-TimeoutMin`: baseline, settle, and the longer visits and contact waits.
A driver that passes `-TimeoutMin` itself has to allow for it.

### Lines

```
RWT PERF <phase> <id> <type> : key=value key=value ...
RWT PERF ERROR - - : <message>
```

- Phases: `baseline`, `before` (just before the player is moved to a visit or contact), `sample` (every `sample` seconds
  while there), `after` (at the end of the visit or contact wait, before that visit's directives), `settle`. There is no
  `end` line.
- `<id> <type>`: the instruction's id and type for a visit; the directive's grid and `contact` for a contact; `- -` for
  baseline and settle.
- `ERROR`: `rwt\perf.txt` is not valid array text (the defaults are used), or an entry is not `[key, number]` (it is
  skipped).

| Key | Value |
| --- | --- |
| `t` | Mission time, seconds. |
| `fps` | `diag_fps` on the machine running the mission: the server's own on a dedicated server. |
| `fpsMin` | Lowest FPS since the previous `RWT PERF` line (polled every 0.5 s). |
| `ai` | Living units that are not players. |
| `groups` | All groups. |
| `vehicles` | Vehicles of every kind, statics included, wrecks included. |
| `dead` | Dead bodies (`allDeadMen`). |
| `scripts` | Active scheduled scripts, all kinds added up (`diag_activeScripts`). |
| `objects` | Mission objects. Only on `before` and `after`, since it walks every object. |
| `players` | Connected players, headless clients left out. |
| `own` | `units/groups/vehicles` carrying this instruction id's tag, found as the `kill` directive finds them. Visits only: not on contact, baseline or settle lines, since a contact's waves carry their zone's id, not the grid. |

Numbers are whole. Keys may be added later; ignore keys you don't know.

### What stays spawned after the player moves on

Several systems take their units out once no player is near, so the `settle` figures cover only what is still in the
world near the end of the tour, not everything the import placed. Near and Waterway Ambushes that never sprang despawn and re-arm about a minute after
players leave; Logistics Route carriers, and cached Foot Patrols, Civilian Trail Patrols, Convoys and Boat Routes (the default), go back to data once no
player is within their trigger radius plus 200 m and keep moving along their route; uncached convoys and boat routes,
civilian traffic and civilian residents are deleted at their end or once no player is near (each module's delete
distance); Trackers that gave up, and Reinforcements groups that went cold, are deleted. Uncached Foot Patrols, Area
Patrols, Camp sentries, Static Defense crews, Mounted QRF and objective defenders stay until killed.

A cached Foot Patrol, Civilian Trail Patrol, Convoy or Boat Route sets off at mission start, so by the time the tour visits its grid it may be further
away than its trigger radius and nothing of it is on the map: `own` is 0 and a `kill` directive on it fails. Send
`["cached", false]` in that instruction when a run needs its units at the grid.
