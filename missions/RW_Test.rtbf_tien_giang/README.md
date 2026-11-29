# RW Test mission

A Tien Giang mission for testing RW systems in game. Spawn any system on demand, check it against a list,
and record a verdict.

## Setup

1. Run `powershell -ExecutionPolicy Bypass -File tools\dev-link.ps1` once. It links this folder into
   `Documents\Arma 3\missions`. Add `-ArmaProfile <name>` for a profile under `Arma 3 - Other Profiles`.
2. Start Arma with the RW_2 mod set and `-filePatching`, or rebuild with `tools\build.ps1` first. The spawn
   PASS/WARN reports need the current `RW_fnc_warn`. The health check fails if the loaded rw_core is older.
3. Open the mission in Eden (Tien Giang > RW_Test) and play it from there (Play in Singleplayer or Multiplayer).
   Missions in the profile folder are not listed under Scenarios.

## In game

Everything is in the ACE self-interaction menu under **RW Test**:

- **One submenu per category, one entry per system.** Each entry has Spawn at site, Spawn at map click (systems
  that don't need a particular road or river), Teleport near (just outside the trigger), Teleport onto site, Show
  result, What to check, Mark passed, and Mark failed.
- **Tools:** health check, smoke test (spawns every system), copy test report to the clipboard, debug markers,
  debug for new spawns, god mode, hidden from AI, heal, arsenal, Zeus, time skip and multiplier, and delete AI.

The map diary has the same checklist under **RW Test**.

The hub facilities (Home Base, Intel Turn-In, Area Arsenal, ACE Spectator, JIP, Disable ACE Rations, and STABO) start
on their own. AI Crew is for boats, so it is spawned on demand on the river instead.

`mission.sqm` places Campaign Core (with the header-only `rw_import.txt`, so `#rwexport` works), the twelve
mission-wide settings modules, Debug, and Performance Monitor, all with default settings. They check for their module
once at start, so they cannot be spawned later. They are always on and affect every test: for example, the RON System
gives a group leader the ACE actions to take a RON and, in the next session, to move the team back to it, and Covert
Disguise headgear makes enemy AI ignore you. Delete a module in Eden to test without it.

## What is checked automatically

- **At start, and again from Tools,** the health check confirms:
  - the map is Tien Giang;
  - the loaded rw_core is current;
  - Campaign Core loaded the import;
  - every RW function compiled;
  - every catalog instruction type has a handler;
  - every mission-wide module is placed;
  - every classname in the catalog exists;
  - every grid is on the map.

  It also lists RW warnings raised so far, and instruction types the catalog does not cover.
- **Every spawn** reports PASS when no RW warning followed within 3 seconds, otherwise WARN.

Everything is logged to the RPT with the prefix `RWT`. `tools\rpt.ps1` summarizes it.

## Unattended run

`powershell -ExecutionPolicy Bypass -File tools\test-run.ps1` tests without anyone at the keyboard (about 25 minutes).
Close the Arma 3 Launcher first and keep Steam running. It rebuilds the mod, then starts Arma with the mods of the
`RW2_testing` launcher preset (`-Preset` picks another) straight into a copy of this mission through Arma's
`-autotest` option. The copy and the results go in `%TEMP%\RW_test_run\<RunId>\`, so a run never writes into this
folder. While `rwt\autorun.txt` exists in the copy, the mission runs `RWT_fnc_autorun` on its own:

- the health check;
- the smoke test;
- a tour that puts the player on each spawned site for 25 seconds, so the systems actually spawn, and logs the RW
  warnings raised there.

It ends the mission when done. Only the runner's copy has the flag file, so a normal start never runs this. The runner
closes Arma when the run finishes or stalls, prints the `tools\rpt.ps1` summary, and writes `results.json`. It exits 0
when the run finished with no script errors.

`-Mode import -ImportFile <rw_import.txt>` plays an import instead of the catalog: the copy's RW Core module gets the
import's campaign ID, and `RWT_fnc_importRun` visits each instruction's grid and logs the export. The run plays on the
map named in the import header (or `-World`); on other maps the hub stays at its Tien Giang coordinates. This is the E2E
harness mode; [tools/TEST_HARNESS.md](../../tools/TEST_HARNESS.md) is its contract. The RW Core module here carries the
campaign ID `RW_Campaign1` explicitly (it was the module's default), so this mission's own `rw_import.txt` still loads. A tour PASS means no warning was raised. It does not mean the system behaved
correctly: systems that need combat or player actions, such as Mounted QRF, Reinforcements and Soil Sample, are not
exercised.

`-Mode mapindex` runs a Map Index scan of the whole map instead: `RWT_fnc_mapIndexRun` creates a Map Index module with
its default settings, waits for the scan, and logs the index to the RPT in chunks, which the runner joins into
`map_index.txt` in the run folder. The module also copies the index to the clipboard. The scan can take an hour or
more, so the timeout defaults to 240 minutes. `-World <name>` scans another map, for example `-World rtbf_november_seven`:
the runner names its copy `RW_Test.<name>`, which is how Arma picks the map. The map's mod must be in the preset.

`-Mode probe -ProbeFile <script.sqf>` runs a one-off investigation script (kept in `tools\probes`) in the mission:
`RWT_fnc_probeRun` runs the copy at `rwt\probe.sqf`, and the runner gathers every `RWT PROBE ...` line it logs into
`probe.txt` in the run folder.

`python tools\static_check.py` runs the checks that need no game in a few seconds. `--import <file>` checks only
that import file, including what import mode needs.

## Files

| File | Purpose |
| --- | --- |
| `rwt/catalog.txt` | The systems: one instruction per entry (the same format as `rw_import.txt`), plus title, checks, and props. Pure data, read with `parseSimpleArray`, so no comments. |
| `rwt/functions/` | Mission functions (`RWT_fnc_*`). |
| `mission.sqm` | Text format: four playable SOG slots at the hub, the respawn marker, Zeus, and the settings modules. |

## Adding a system

Add an entry to `rwt/catalog.txt` with `key` (same as the instruction `id`), `title`, `auto` (false), `movable`,
`props`, `checks`, and `instruction`.

A prop is `[name, class, [dx, dy], direction, side]`, created around the site before the instruction runs. Any text
in the instruction equal to `name` is replaced by the prop's unique object name. Run the health check to confirm the
new entry has a handler, valid classnames, and valid grids.
