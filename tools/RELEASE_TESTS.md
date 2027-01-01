# Release tests

Run this list before each RW_2 release. It catches a change in one system that quietly breaks another, which testing
only the new work does not. It takes about 2 hours of Arma time, so it suits an overnight run.

These runs open Arma, so get a test slot first. Run them one at a time. How the runner works is in
[TEST_HARNESS.md](TEST_HARNESS.md).

## The list

Step 1 builds the mod. Every later step uses `-NoBuild`, so all of them test the same build.

| # | Test | A failure means | Minutes |
| --- | --- | --- | --- |
| 0 | `python tools\static_check.py` | The code or an example import has a mistake. Fix it before opening Arma. | under 1 |
| 1 | Import run of `examples\rw_import_test_all.txt` | A system no longer starts from an import, or the export is broken. | 25 |
| 2 | `medium.sqf` | One of many systems broke: import queue, wiretap, villagers, radio hunters, tracker dogs, garrisons, Smarter AA or AI Crew. | 11 |
| 3 | `low.sqf` | One of many systems broke: sounds, traffic, convoys, Mounted QRF, Near Ambush, booby traps, Bad Civi or Area Patrol. | 7 |
| 4 | `prisoners.sqf` | Handcuffed prisoners vanish, or a lost film roll blocks its objective. | 6 |
| 5 | `latejoin.sqf` | Players who join late see wrong faces, poses or actions. | 7 |
| 6 | `campsit.sqf` | Camp sentries stand up, or don't notice players. | 9 |
| 7 | `lrstall.sqf` | A Logistics Route load gets stuck and holds up the rest. | 21 |
| 8 | `ron.sqf` | Teams lose their RON save, position or gear. | 3 |
| 9 | `hbturnin.sqf` | Intel, film or soil can't be collected or turned in at a Home Base. | 8 |
| 10 | `mobileaa_noaa.sqf` | AA crews don't fire or move as they should. This is the version without Smarter AA, as campaign missions play. | 12 |
| 11 | `reconphoto.sqf` | Photos aren't recorded, or aren't credited when turned in. | 3 |

## Commands

Run from the repository folder, with Steam running and the Arma 3 Launcher closed.

Step 1:

```powershell
powershell -ExecutionPolicy Bypass -File tools\test-run.ps1 -Mode import -Dedicated -ImportFile examples\rw_import_test_all.txt -RunId release_0936_import
```

Steps 2 to 11, with the probe's name in both places:

```powershell
powershell -ExecutionPolicy Bypass -File tools\test-run.ps1 -Mode probe -Dedicated -NoBuild -ProbeFile tools\probes\<name>.sqf -RunId release_0936_<name>
```

`0936` stands for version 0.9.36. A run name can't contain dots, and each one can be used only once, so add `_b` for a
second try. Results go to `%TEMP%\RW_test_run\<RunId>\`.

## Did it pass?

The last lines the runner prints give the result, and `results.json` keeps it.

A probe passed when all of these are true:

- `probeResult` is `pass`. `fail` means a check failed. `unfinished` means the probe stopped before the end, and that is
  a fail too.
- `outcome` is `finished` and `clientJoined` is `true`.
- `scriptErrors` is 0, so the run exits 0. The exception is `medium`, which causes one error on purpose (`RWP_broken`).
  It always has 1 and exits 1, so go by its `probeResult`.

The import run passed when `loaded` and `exportOk` are `true`, `scriptErrors` is 0, and no instruction has the status
`ERROR` or `SKIP`. Read each `WARN`. This one is known, and it makes the run exit 1:

- `L04_LR_Trail`: stage 3 has no trail for part of its way.

`L10_MM_Crew` may also warn that it found no firing position. It picks spots at random and keeps trying.

`clientScriptErrors` is often 1. That error comes from another mod when its text has `KPR_f` in it. Anything else there
needs a look.

## When something fails

1. Read the failed lines in `probe.txt`. A failed `control` line means the test set itself up badly, so it says nothing about the mod.
2. Run that probe once more, under a new run name.
3. If a check that isn't a `control` fails again, don't release until it is explained.
4. After a fix in `addons\`, build again and rerun the failed test, `medium` and `low`.

When everything passes, sign that same build and release it. Building again would release something that wasn't tested.

## Add these when you changed that system

| You changed | Also run |
| --- | --- |
| Home Base areas, or where anything spawns or walks | `hbspawn`, `hbanchor`, `hbroute` |
| Home Base rations | `hbrations` |
| Remains or body bags | `remains` |
| Mobile AA or Smarter AA | `mobileaa` |
| Mobile Mortar | `mortarwatch` |
| Logistics Route hand-offs | `lrhandoff` |
| Camp sentries' sight | `campsight` |
| Objective sentry poses, or Foot Patrol breaks | `sentryidle`, `posednotice`, `fpbreakfeature` |
| Footprints | `footprints` |
| Convoy spawning | `convoyspawn` |
| Boat Route | `boatroute` |
| Civilian Trail Patrol | `trailpatrol` |
| Booby traps | `btside` |
| Static Defense | `sdstagger` |
| Spawning for aircraft | `airspawn` |
| Air kills or the prisoner count in the export | `airprisoners` |
| Player Options traits | `playertraits` |
| Covert Disguise | `disguise` |
| The version check | `versioncheck` |
| The Building Index or Map Index scan | `buildingsize` |

Some of these only log facts and give `probeResult` `none`, so read their `probe.txt`. The other files in `tools\probes\`
answered one question each and are kept for reference.

## Keeping the list useful

- Keep the main list to about 2 hours. To add a test, take one out or show that it is worth the time.
- Add a probe when a fault reaches players that this list missed.

## Runs

Add a line for each full run.

| Date | Version | Result |
| --- | --- | --- |
| | | No full run yet. The minutes above come from single runs between November 2026 and January 2027. |
