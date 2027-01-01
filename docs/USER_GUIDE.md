# RW_2 User Guide

This guide takes you from installing RW_2 to running a campaign across several sessions. It is written for mission
makers and server admins. You don't need to write any code.

[Back to the README](../README.md)

## Contents

1. [How RW_2 works](#1-how-rw_2-works)
2. [Install the mod](#2-install-the-mod)
3. [Your first mission in Eden](#3-your-first-mission-in-eden)
4. [Add a campaign: Campaign Core and the import file](#4-add-a-campaign-campaign-core-and-the-import-file)
5. [Write the import file](#5-write-the-import-file)
6. [Run a session](#6-run-a-session)
7. [Export the results](#7-export-the-results)
8. [Carry the campaign into the next cycle](#8-carry-the-campaign-into-the-next-cycle)
9. [Debugging and checking your work](#9-debugging-and-checking-your-work)
10. [FAQ](#10-faq)

---

## 1. How RW_2 works

RW_2 is a set of Eden modules. Each module is one *system*: a patrol, an ambush, an objective, a village, a weather
setting, and so on. There are two ways to use them:

- **Eden only.** Place modules in the editor and set their attributes, like any other Arma module. This is enough for
  a one-off mission.
- **Campaign.** Place a **Campaign Core** module and put a file named `rw_import.txt` in the mission folder. That file
  can create any number of systems at given grid references and can override mission-wide settings. At the end of the
  session an admin types `#rwexport` to get the results, and the campaign backend uses them to write the next
  `rw_import.txt`.

You can mix both. Modules placed in Eden and systems created from the import file run side by side, and both appear in
the export.

A full campaign cycle looks like this:

```
1. Backend writes rw_import.txt (cycle N)
2. Put it in the mission folder and start the mission
3. Players play the session
4. Admin types #rwexport and saves the text
5. Backend reads the export and writes rw_import.txt (cycle N+1)
```

---

## 2. Install the mod

### Requirements

Load these mods along with RW_2, on every client and on the server:

- CBA_A3
- ACE3
- S.O.G. Prairie Fire (Creator DLC)
- Unsung Redux
- Quyet Thang

Optional:

- **ACRE2**, for the Radio module. Without it the Radio module does nothing.
- **LAMBS Danger**, if you want patrols to use LAMBS group reinforcement.
- **Glass**, for the Sensor System module. Without it that module does nothing.

### Installing

1. Get the packed `RW_2` mod folder (or build it yourself, see below).
2. In the Arma 3 Launcher, go to **Mods > Local mod** and select the `RW_2` folder.
3. Enable RW_2 together with the required mods. Save it as a preset so the server and every player load the same set.
4. On a dedicated server, add RW_2 to the `-mod=` line along with the other mods.

### Building from source

1. Install **Arma 3 Tools** from Steam and run it once.
2. Make sure Steam is running.
3. In the repository folder, run:

   ```powershell
   powershell -ExecutionPolicy Bypass -File tools\build.ps1
   ```

4. The packed mod is written to `Finished\RW_2`, next to the repository folder.

---

## 3. Your first mission in Eden

Start with an Eden-only mission to see how the modules behave.

1. Open Eden on any map with the RW_2 mod set loaded.
2. Place a playable BLUFOR group.
3. Open the module list (**Systems** (F5) > **Modules**). The RW_2 modules are in seven categories:
   - **RW Core**: campaign and mission-wide settings
   - **RW Systems**: patrols, ambushes, trackers, intel and informants
   - **RW Objectives**: things for players to destroy, capture, rescue, photograph or collect
   - **RW Ambience**: civilian boats and traffic, animals and sounds
   - **RW QOL**: side chat limits and AI boat gunners
   - **RW Admin Tools**: Debug and Performance Monitoring
   - **RW Indexing**: developer tools that scan the map (leave them out of real missions)
4. Place a **Foot Patrol** module within 100 m of a trail or track, about 1 km from your group. Double-click it and
   look at the attributes. Every attribute has a tooltip. The defaults work (a Quyet Thang PAVN squad that starts
   walking its trail at mission start and appears when BLUFOR comes within 500 m of it), so you can leave them as
   they are.
5. Place a **Debug** module anywhere. It turns on debug for every RW system in the mission. In single player the debug
   markers show automatically.
6. Press **Play in Singleplayer**. Open the map: the Debug markers show the patrol's route and a grey triangle
   where the patrol is while it is off the map. Walk toward it and it appears when you come within range (the
   triangle turns red). Walk away and it goes back off the map, still walking.

That's the basic pattern for every system: place the module, set its attributes, and it does the rest. Most systems
**spawn only when the trigger side comes near**, so they cost nothing until players get close.

### Things a lot of systems share

- **Trigger side and radius.** The side that wakes the system up (usually `west`) and how close it has to get.
- **Spawn mode.** Some systems can spawn at mission start, on a trigger, or only when detected.
- **Cached.** Foot Patrol, Civilian Trail Patrol, Convoy and Boat Route are cached by default: from mission start they walk or drive their route as
  data, cost almost nothing while nobody is near, and appear wherever they have got to when the trigger side comes
  within the trigger radius. They go back to data 200 m further out and keep the men, loadouts, damage and cargo
  they had. Turn **Cached** off for the old behaviour, where the trigger or timer spawns them.
- **Air trigger radius** (`airRadius`, default 4000 m). A player of the trigger side flying a helicopter or plane this
  close, at any height, spawns the system just as a ground player inside the trigger radius would, so air crews find
  something to recon. This applies to Camp, Static Defense (trigger mode only), the objective sites, Area Patrol, Foot
  Patrol, Convoy, Boat Route, Logistics Route, Civilian Traffic, Civilian Trail Patrol, Civilian Activity and
  Waterway Ambience. Cached groups, Logistics Route stages and Civilian Activity villages stay on the map while the
  aircraft is within 200 m more. A helicopter set down on the ground counts only as ground. Near Ambush, Waterway
  Ambush, Tracker, Reinforcements, Mounted QRF, Booby Trap Area and footprints stay ground only. Set it to 0 to keep
  one module ground only. Camps, sites and guns stay once spawned, so long flights over the area spawn a lot of it.
- **Active time.** Day, night or both.
- **Intel drops.** Systems that spawn enemy AI can give some of them intel items. Players hand these in at a
  **Home Base** or an **Intel Turn-In**.
- **ID.** Every system has an ID. In Eden it defaults to the module's grid. IDs must be unique across the whole
  mission because all results share one table.

### Facilities most missions want

| Module | Why |
| --- | --- |
| **Home Base** | Required for HVT, POW and Brightlight: captives must be brought here, handcuffed. Captives count once inside its **turn-in radius** (50 m by default). Players anywhere inside its **exclusion radius** (500 m by default) get **Turn in intel** in their ACE self-interaction menu, which hands in everything an Intel Turn-In takes; no object is needed, and a synced object still works. Radio calls made here don't draw patrols, and players leave no tracks here. RW systems pick no spawn spots inside its exclusion area: Civilian Activity leaves out homes, fields and fishing spots there, and traps, ambush lines, land and waterway animals, trackers, radio hunters, reinforcements, QRF columns, random-zone traffic, garrison posts, rovers, bad civis, captives, the SR-71 blackbox and the downed pilot are placed outside it. An instruction whose own grid or position is inside the area (an objective, decoy, camp, static gun site, Kit Carson, village centre, Area Patrol, Booby Trap Area, Near Ambush, Tracker or Waterway Ambush) is moved just outside it with a warning, and its result reports the new grid. Player tools (Area Arsenal, JIP, Spectator, AI Crew) are not moved. Our AI also keep out: road and trail routes (traffic, convoys, foot and trail patrols, logistics trucks) go round a base, and their start, end and points of interest move to the nearest road outside; a boat route, waterway lane or logistics route that crosses a base is skipped with a warning; patrol waypoints, flee and search moves stop at the edge, and Tracker teams and radio hunters do not follow players in. Every 10 seconds any RW unit found inside a base is sent back out, except Mounted QRF, Reinforcements, AI Crew, prisoners and anyone with players. A group heading for a waypoint on the far side gets extra waypoints round the edge, so it walks round instead of back in; they are removed once it is past. Mortar rounds and POO Site fire can still land inside. With **Disable rations** on (the default; import key `disableRations`) players inside the exclusion area do not get hungry or thirsty: their food and water stay where they are, and drain again once they leave. The Player Options class exemption still applies everywhere. |
| **Intel Turn-In** | Where intel, film rolls, soil samples, wiretap intel and SR-71 blackboxes are handed in away from a Home Base. Sync a table or an officer to it. A Home Base takes the same things anywhere inside its exclusion radius, so a mission with one doesn't need this. |
| **Area Arsenal** | Gives players an ACE arsenal action on a synced box while they are inside the area. |
| **JIP** | Lets players teleport to their group leader from the base, and lets new joiners do it from anywhere for a short time. |

### Mission-wide settings modules

These are **placed once** (AI Tweaks once per side) and affect the whole mission: Player Options, RON System, Emplaced Munitions,
Sensor System, Remains, AI Tweaks, Smarter AA, Ignore Aircraft, Eldest Son, Psychological Warfare, Radio, Time, Date & Weather, Side Chat
Control and Covert Disguise. If one isn't placed, that feature is off.

**Sensor System** needs the Glass mod. It records each Glass MINISID or relay sensor that players plant, and
`#rwexport` lists them under `sensors` with their `id`, `type`, `pos`, `plantedDate`, `plantedTime` and who planted
them (`plantedBy`, `plantedByUid`; `zeus` for a Zeus placement). Sensors recovered or destroyed this session are
listed under `removed` with `how`, `by` and when. RW_2 gives no
sensor intel itself: the backend decides what each sensor picked up, so the module turns off Glass's own sensor
reports to receivers and the relay log. Planting and recovering still work. Sensors placed in Eden are not recorded.

**Remains** keeps the players' fallen in the field between sessions. When a player dies outside every Home Base's
exclusion area, it records his unit class, loadout and face, and keeps his body from the garbage collector. An ACE body
bag made from that body keeps the same record and the same `id`. `#rwexport` lists each body and bag still in the field
under `remains`, with `id`, `kind` (`body` or `bag`), `class`, `unitClass`, `loadout`, `face`, `pos`, `dir`, `diedDate`
and `diedTime`. There is no player name or UID in it: the team says who it was. A body or bag that a player carries,
drags or loads into a vehicle counts where that player or vehicle is. Once it is inside a Home Base's exclusion area it
is listed under `removed` with `how` `recovered`, the `base`, and when. One that no longer exists, or is buried in an ACE
grave, is listed as `gone`. Next session each one comes back where it lay: a body dead, in the same class, loadout and
face, and a bag as the same bag. If ACE's "Remove bodies of disconnected players" deletes the body of a player who
leaves before respawning, Remains lays an identical body back in its place. A player who dies inside a Home Base's
exclusion area is not recorded.

---

## 4. Add a campaign: Campaign Core and the import file

1. Place one **Campaign Core** module (RW Core category).
2. Set its **Campaign ID**, for example `RW_Campaign1`. This must match the `campaignId` in the import file exactly.
3. Save the mission, then open its folder: `Documents\Arma 3\missions\<MissionName>.<map>\` (or
   `Documents\Arma 3 - Other Profiles\<Profile>\missions\...`).
4. Create a file named `rw_import.txt` next to `mission.sqm` with this content, replacing `rtbf_tien_giang` with your
   map's world name:

   ```
   [
     ["header", [
       ["type", "import"],
       ["campaignId", "RW_Campaign1"],
       ["map", "rtbf_tien_giang"],
       ["cycle", 1],
       ["formatVersion", 1]
     ]],
     ["state", []],
     ["instructions", []],
     ["settings", []]
   ]
   ```

5. Play the mission. With no warnings in chat, Campaign Core loaded the file, and `#rwexport` now works.

> **Tip:** The world name is the part after the dot in the mission folder name, for example `rtbf_tien_giang` in
> `RW_Test.rtbf_tien_giang`. In the debug console, `worldName` returns it.

When you export the mission as a PBO or upload it to a server, `rw_import.txt` must go with it, in the root of the
mission.

---

## 5. Write the import file

The import file is plain data. Arma reads it with `parseSimpleArray` and never runs it as code. It has four sections:

| Section | What it holds |
| --- | --- |
| `header` | Which campaign, map, cycle and format this file is for. The mission refuses the file if any of them is wrong. |
| `state` | Reserved. Leave it as `[]`. |
| `instructions` | A list of systems to create, each with a `type`, an `id` and a `grid`. |
| `settings` | Overrides for the mission-wide settings modules, one section per module. |

### Header rules

| Key | Rule |
| --- | --- |
| `type` | Always `"import"`. |
| `campaignId` | Must equal the Campaign Core module's Campaign ID. |
| `map` | Must equal the mission's world name. |
| `cycle` | A number (not text). Usually the campaign day. It is written back in the export. |
| `formatVersion` | `1`. |

### Instructions

Each instruction is a list of `[key, value]` pairs. Every one needs:

- `type`: the system, for example `footPatrol` or `destroy` (see the table below).
- `id`: a unique name with no spaces, for example `L01_FP_Trail`.
- `grid`: an **8-digit grid as text, in quotes**, for example `"03070712"`. That's 4 digits of easting and 4 of
  northing, a 10 m square. Keep leading zeros: `"03070712"`, not `3070712`.

Everything else is the same setting you see in the module's Eden attributes, with the name in lowerCamelCase
(`triggerRadius`, `unitClassnames`). A setting you leave out uses the module's default.

Here is a foot patrol:

```
["instructions", [
  [
    ["type", "footPatrol"],
    ["id", "L01_FP_Trail"],
    ["grid", "03070712"],
    ["targetSide", "east"],
    ["unitClassnames", ["vn_o_men_nva_01", "vn_o_men_nva_07", "vn_o_men_nva_08"]],
    ["triggerSide", "west"],
    ["triggerRadius", 600],
    ["intelChance", 50]
  ]
]]
```

Sides are always the lowercase words `east`, `west`, `independent` or `civilian`.

**The quickest way to write an instruction is to copy one from [`examples/`](../examples/).** 
[`rw_import_test_all.txt`](../examples/rw_import_test_all.txt) has a working instruction for every type plus a full
`settings` section. Smaller files such as `rw_import_brightlight.txt` and `rw_import_logisticsroute.txt` show a single
system in more detail.

#### Instruction types

| Type | Module | | Type | Module |
| --- | --- | --- | --- | --- |
| `homeBase` | Home Base | | `destroy` | Destroy |
| `intelTurnIn` | Intel Turn-In | | `destroyComms` | Destroy Comms |
| `areaArsenal` | Area Arsenal | | `photograph` | Photograph |
| `jip` | JIP | | `soilSample` | Soil Sample |
| `spectator` | ACE Spectator | | `sr71` | SR71 Blackbox Recovery |
| `aiCrew` | AI Crew | | `brightlight` | Brightlight |
| `badCivi` | Bad Civi | | `hvt` | HVT |
| `kitCarson` | Kit Carson | | `pow` | POW |
| `areaPatrol` | Area Patrol | | `poo` | POO Site |
| `footPatrol` | Foot Patrol | | `mobileMortar` | Mobile Mortar Crews |
| `staticDefense` | Static Defense | | `wiretap` | Wiretap |
| `nearAmbush` | Near Ambush | | `convoy` | Convoy |
| `waterwayAmbush` | Waterway Ambush | | `boatRoute` | Boat Route |
| `boobyTrapArea` | Booby Trap Area | | `camp` | Camp |
| `tracker` | Tracker | | `generic` | Generic Objective |
| `reinforcements` | Reinforcements | | `civilianActivity` | Civilian Activity |
| `mountedQrf` | Mounted QRF | | `civilianTraffic` | Civilian Traffic |
| `logisticsRoute` | Logistics Route | | `waterwayAmbience` | Waterway Ambience |
| | | | `ambientSound` | Ambient Sound |
| | | | `landAnimals` | Land Animals |
| | | | `civilianTrailPatrol` | Civilian Trail Patrol |
| | | | `mobileAA` | Mobile AA Crews |

Home Base instructions always run first, so an HVT or POW instruction can appear anywhere in the list.

#### Facilities that need an object

Area Arsenal, ACE Spectator, AI Crew and Bad Civi work on objects you place in Eden. A Home Base can have one too, as
an extra place to turn in intel. Give the object a **variable name** in Eden and put that name in the instruction
(`referenceObject`, `object` or the module's equivalent setting). For example, a Home Base whose turn-in table is named `test_intel`:

```
[
  ["type", "homeBase"],
  ["id", "HUB_HB_Base"],
  ["grid", "05210606"],
  ["referenceObject", "test_intel"],
  ["turnInRadius", 50],
  ["exclusionRadius", 500]
]
```

#### Compositions

Objectives such as Destroy, HVT and POW spawn a *composition*: a list of objects around the site. Each entry is
`[classname, [x, y, z], direction, isTarget]`, with offsets in metres from the centre and the composition facing north.
Mark the target object with `true`:

```
["composition", [
  ["vn_o_ammobox_full_06", [0.27, 2.55, 0], 0, true],
  ["Land_vn_shed_07_f", [-0.24, 3.02, 0], 0],
  ["Land_vn_o_shelter_01", [-3.96, 8.64, 0], 247.8]
]]
```

To make one, build it in Eden facing north, place a **Composition Grabber** module, play the mission, walk to the
composition and use **ACE self-interaction > RW Indexing > Grab composition**. The data is copied to your clipboard,
ready to paste into an objective's **Composition** field or an import instruction.

### Settings sections

A settings section replaces the Eden values of one mission-wide module. **The module must still be placed in Eden.**
The section only changes its values. A section for a module that isn't placed is ignored.

| Section | Module |
| --- | --- |
| `playerOptions` | Player Options |
| `ron` | RON System |
| `emplacedMunitions` | Emplaced Munitions |
| `sensorSystem` | Sensor System |
| `remains` | Remains |
| `aiTweaks` | AI Tweaks |
| `smarterAA` | Smarter AA |
| `ignoreAircraft` | Ignore Aircraft |
| `eldestSon` | Eldest Son |
| `psychWarfare` | Psychological Warfare |
| `radio` | Radio |
| `weather` | Time, Date & Weather |
| `sideChat` | Side Chat Control |
| `covertDisguise` | Covert Disguise |

For example:

```
["settings", [
  ["playerOptions", [
    ["viewDistanceEnabled", true],
    ["viewDistanceMax", 3000]
  ]],
  ["weather", [
    ["defaultWeather", "clear"],
    ["defaultDate", "1968-03-12"],
    ["defaultTime", "06:30"]
  ]]
]]
```

### Check the file before you play

If you have Python, you can check the file in a few seconds without starting Arma. The checker reads the map from the
header and checks the grids against that map's size. It knows every map that has an index in
[`examples/`](../examples/). For any other map it gives a warning and uses Tien Giang's size.

```powershell
python tools\static_check.py --import "C:\path\to\rw_import.txt"
```

It checks that the file parses, that every type exists, that IDs are unique and have no spaces, that grids are on the
map, and that the header is complete. Exit code 0 means nothing failed, though there may still be warnings.

---

## 6. Run a session

1. Put the cycle's `rw_import.txt` in the mission folder (or pack it into the mission PBO).
2. Start the mission: in Eden, hosted, or on a dedicated server.
3. Watch chat in the first seconds. Any problem with the import appears as a message starting with **RW Core:**, and
   players who join later see the same messages. The same lines go to the server RPT.
4. Play. Systems wake up as players move around the map.

### Admin commands

Log in as admin (`#login <password>`) on a server. When you play alone or host the session yourself, you already
count as admin.

| Command | What it does |
| --- | --- |
| `#rwexport` | Opens the campaign export window. |
| `#rwdebug` | Shows or hides RW debug markers on your map (needs a Debug module or Debug turned on in a system). |
| `#rwperf` | Turns the live performance view on or off. `#rwperf snap` shows a one-off snapshot. |
| `#rwwipe <name or UID>` | Deletes one player's RON save. |

Debug markers, the performance view and the RON save wipe are also in the ACE self-interaction menu.

### What players interact with

Most of RW_2 shows up for players as ACE interactions:

- **Turn in intel** at an Intel Turn-In, or from the self-interaction menu anywhere inside a Home Base's exclusion radius.
- **Handcuff** HVTs, POWs and downed pilots (ACE captives) and bring them to the Home Base.
- **Ask** villagers about the area (Civilian Activity), **question** captured couriers (Logistics Route) and **buy
  tips** from a Kit Carson informant.
- **Collect soil** with an empty tin can (Soil Sample), **climb** a telephone pole to tap a line (Wiretap), **take
  photos** with the SOG camera (Photograph). Photos of enemy troops, vehicles, bodies and wrecks also go on the
  photographer's film roll as recon photos, reported when the roll is turned in at an Intel Turn-In or a Home
  Base.
- **Plant** death cards (Psychological Warfare) and Eldest Son rounds on enemy dead.
- **Request AI gunners** for a boat (AI Crew).
- **Open the arsenal**, **teleport to the leader** (JIP) and **enter spectator** at the base.
- **RON Here?** saves the leader's team where it stands, and next session **Move Team to RON?** takes it back there
  (RON System, group leaders only).

---

## 7. Export the results

Export at the end of the session, before the mission ends. The results only exist while the mission is running, though the server also keeps a copy in its RPT (see below).

1. As a logged-in admin, type `#rwexport` in chat.
2. A window opens with the export text already selected. Press **Ctrl+C** to copy it.
3. Paste it into a text file, for example `rw_export_cycle1.txt`, or straight into the campaign backend.

**The export is also kept in the server's RPT log.** With Campaign Core placed, the server writes the export to its
RPT as `RW EXPORT` lines: about 15 seconds after results change, every ten minutes even with no change, and when a
player leaves. It may write one more when the mission ends, but not when the server is shut down, so don't count on
that one. A host who shuts down within 15 seconds of the last result, with nobody leaving first, can still lose that
result from the log, so typing `#rwexport` before ending is safest. `#rwexport` writes a copy there too, marked `admin`. If nobody exported, or the server
crashed or restarted, the latest copy is still in the RPT, and the backend can read it from the log file in place of
a paste. On a dedicated server the RPT is in the server's `-profiles` folder. A server started with `-noLogs` writes
no RPT, so there `#rwexport` is the only way. Every copy reads every grid and the mission clock when it is written,
so the newest complete copy is the one to use, whatever wrote it.

Each copy in the RPT is one block of lines:

```
RW EXPORT begin <n> <source> <cycle> <lines> <chars> <campaignId>
RW EXPORT line <n> <i> <up to 900 characters of the export>
RW EXPORT end <n> <chars>
```

`<n>` counts the copies written this mission, from 1. `<source>` is `admin`, `auto`, `leave` or `end`. The `line` texts, joined in
order, are exactly the text `#rwexport` shows. A block without its `end` line was cut off and should be skipped.

**Spawn and despawn lines for replay checks.** The RPT also gets one line each time a system spawns men or vehicles,
and one when RW_2 deletes them, so a replay recording (for example the Drewski Replay Mod's) can be tied to the
instruction behind each unit by its netId:

```
RW Spawn "<campaignId>" <cycle> "<instructionId>" <netId>,<netId>,...
RW Despawn "<campaignId>" <cycle> "<instructionId>" <reason> <netId>,...
```

Both IDs are in double quotes because they may contain spaces. A long list is split over several lines with the same
start. Only men and vehicles (static guns, aircraft and boats included) are listed: every system's men and vehicles,
the Brightlight pilot, HVT and POW captives, Kit Carson, AI Crew gunners and each Mobile Mortar tube. A respawned group
gives a new `RW Spawn` line. The despawn reason is `cache`, `leave`, `arrived`, `handoff`, `caDespawn`, `lrDespawn`,
`acRelease`, `pack` (a Mobile Mortar tube or Mobile AA gun taken down), `unsprung` (a Near Ambush nobody walked into), `stash` (a Logistics Route boat left at the stash), `leftover` (Logistics
Route men and vehicles cleared once players are away), `guard` (a Logistics Route stash guard), a Civilian Traffic reason (`despawn`, `done`, `stuckFar`, `stuckNear`), `deleted`
for any other delete of a living unit, or `corpse` when the dead are cleaned up.

The export looks like this:

```
[
  ["header", [["type","export"], ["campaignId","RW_Campaign1"], ["map","rtbf_tien_giang"], ["cycle",1], ["formatVersion",1]]],
  ["rwVersion", "0.9.1"],
  ["results", [
    ["L01_FP_Trail", [["type","footPatrol"], ["detected",true], ["kia",3], ["enemyKilled",1], ["contacts",[...]], ...]],
    ["L06_DS_Cache", [["type","destroy"], ["status","destroyed"], ["completedBy","Alpha 1-1"], ...]],
    ["weather", [...]],
    ["players", [...]]
  ]]
]
```

Each result is keyed by the system's ID. Common fields:

| Field | Meaning |
| --- | --- |
| `status` | Objectives: `pending`, `spawned`, `engaged`, the completed state (`destroyed`, `captured`, `rescued`...) or `failed`. |
| `progress` | Objectives: `[done, required]`. |
| `completedBy`, `completedAt` | Which group completed the objective, and when. |
| `detected` | Whether the system's AI spotted the players. |
| `kia` | The system's own losses. |
| `enemyKilled` | Players or friendlies the system killed. |
| `contacts` | Grids of its latest contacts. |

Mission-wide systems report under fixed IDs: `weather`, `players`, `ron`, `emplaced`, `sensors`, `remains`, `smarterAA`,
`radio`, `eldestSon`, `psychWarfare`, `air` and `prisoners`.

`air` reports what aircraft killed or destroyed among the men, vehicles, guns and targets RW_2 systems spawned. It counts
only kills made from an aircraft whose crew is on a player's side, while the shooter is alive and in the aircraft, so a
crash is not a strike. Weapon releases are not tracked. RETRO Fire Support's Arc Light, Daisy Cutter and gunship
credit their rounds to the player who called them, so a kill by that player, or with no killer, inside one of those
strikes' areas while it is running counts too, credited to the caller's group. `men` has one row per system with `from` (its ID), `count` and
`by` (the crews' group callsigns). `destroyed` has one row per vehicle, gun or target with `from`, `class`, `grid`,
`seconds` (mission time), `aircraft` (its class) and `by`. Each system's own losses still count in its own result as
well. The result is left out until something is destroyed from the air.

`prisoners` lists, in order, each enemy soldier brought alive and handcuffed into a Home Base's exclusion area. Civilians
and HVT or POW captives are left out, because their objectives report them. Each row has `class`, `side`, `from` (the ID
of the system that spawned him, or empty for an Eden unit), `takenGrid` (where he was first seen handcuffed), `base`,
`broughtAt` (mission time) and `by` (the group callsign credited). A man stays listed if he dies afterwards. The result
appears once the first prisoner is brought in.

Anyone players have handcuffed stays in the world when the system that spawned him clears its men away, and so does a
vehicle he is sitting in.

Each Home Base reports a `homeBase` result under its ID with its `grid`, `turnInRadius`, `exclusionRadius`,
`height` and `disableRations`, so the backend knows where every base is. `referenceObject` is the variable name of its intel turn-in
object (empty when it has none, or when an Eden-synced object has no variable name). Every base takes intel inside its
exclusion radius, so `hasIntelTurnIn` is always true and the result lists the base's `itemsTotal` and `turnIns`, instead of a
separate `intelTurnIn` result. Before 0.9.35 `hasIntelTurnIn` was false, without those two fields, for a base with no
turn-in object.

A `mobileAA` result adds `gunClass`, `roundsFired`, `firingPositions` (positions it fired from), `moves`,
`lastFiringGrid`, `gunsLost` (1 once its gun was destroyed; the crew gets no other), `crewAlive`, `aircraftEngaged` and `aircraftDowned`.
`aircraftEngaged` has one row per aircraft per firing position with `class`, `grid` (the aircraft's, at the first shot),
`firingGrid`, `clock`, `seconds`, `rounds` and `by` (the aircraft crew's group callsign). `aircraftDowned` has one row per
aircraft the crew brought down, with `class`, `grid`, `firingGrid`, `clock`, `seconds` and `by`; a crash with no known
killer counts when the crew fired at it in the last 30 seconds. Place Smarter AA in the same mission and it runs the
gun's aiming and fire, whatever its gun whitelist says. The gunner fires only at aircraft. The crew stays on the gun when enemies on the ground are near,
and fights on foot only when it meets them between positions. If the gun is destroyed the crew stays there without one.

You can export as often as you like during a session. Each export shows everything up to that moment.

---

## 8. Carry the campaign into the next cycle

The next import is usually written by the campaign backend from the export. If you write imports by hand, these are
the parts to carry over:

1. **Raise `cycle`** in the header by one.
2. **Objectives:** send each objective again with the `status` the export reported. An objective imported in its
   completed state spawns that way and doesn't re-arm. A destroyed cache spawns destroyed with no defenders, and a
   rescued POW or captured HVT doesn't come back. Leave out an objective to remove it. For a POW with several
   prisoners, also give each prisoner its exported `state` (`extracted` or `dead`) so only the remaining prisoners
   spawn. A Wiretap that was `retrieved` stays completed. With any other status its line stands again. If the export
   says `tapped` is `true`, send `["tapped", true]` with the instruction: the tap is then still in place and can be
   retrieved straight away. Leave it out and the line stands untapped.
   ```
   [
     ["type", "destroy"],
     ["id", "L14_DS_Done"],
     ["grid", "01210641"],
     ["status", "destroyed"],
     ...
   ]
   ```
3. **Mission-wide state** goes back in the `settings` section:
   - `weather`: copy the exported `date`, `time` and `weather` into `defaultDate`, `defaultTime` and
     `defaultWeather`, so the clock picks up where it stopped.
   - `ron`: copy the `players` list from the `ron` result into `players`.
   - `emplacedMunitions`: copy the `munitions` list from the `emplaced` result into `munitions`.
   - `sensorSystem`: copy the `sensors` list (not `removed`) from the `sensors` result into `sensors`. Leave out any sensor the
     enemy found, so it doesn't come back. Keep each `id` as it is: it stays the same across sessions.
   - `remains`: copy the `remains` list (not `removed`) from the `remains` result into `remains`. Keep each row and its
     `id` as they are. A row whose class isn't loaded is reported again unchanged, so it isn't lost.
   - `eldestSon`: copy `chance` from the `eldestSon` result into `chance`.
   - `psychWarfare`: copy `planted` from the `psychWarfare` result into `planted`.
   - `radio`: copy `batteries` from the `radio` result into `batteries`, so radio batteries keep their charge.
4. Systems that don't carry state (patrols, ambushes, trackers, ambience) can be sent again, moved or dropped. Ambush
   status is never carried: you decide whether to send the site again.
5. Put the new `rw_import.txt` in the mission folder and run the next session.

The `rwVersion` in the export tells the backend which RW_2 version wrote it. Everyone should run the same RW_2 version
for the whole campaign.

RW_2 checks this when someone joins. If a player's (or headless client's) RW_2 version differs from the server's, the
player sees a system chat warning with both versions, and the server writes it to its RPT (`RW Version: MISMATCH`) and
tells any logged-in admin (or the host on a hosted server). A client on an RW_2 build from before the check never
reports its version: after 90 seconds in the mission the server flags it the same way and tells the player to update.
The check only warns. It does not kick anyone.

---

## 9. Debugging and checking your work

- **Debug module.** Place one to turn on Debug for every RW system, including ones created from the import. Each
  system writes its log to the RPT and draws its state on the map: objective sites coloured by status, routes, armed
  triggers and tracker trails. Only admins who turn markers on with `#rwdebug` see them. Players never do.
- **Per-system Debug.** Each module and instruction also has its own `debug` setting, if you only want one system.
- **Chat warnings.** Every problem a mission maker has to fix is reported as **RW Core: ...**, naming the system and
  ID and saying what happened as a result (for example, that the system was skipped).
- **The RPT.** Warnings and debug output go to the server RPT (`%LOCALAPPDATA%\Arma 3\` on a client or listen
  server).
- **Performance Monitoring.** Place the module and use `#rwperf` to see frame rate, AI counts, script counts and
  active RW systems on the server and each headless client.
- **RW Test mission.** [`missions/RW_Test.rtbf_tien_giang`](../missions/RW_Test.rtbf_tien_giang/README.md) lets you
  spawn any system on demand from an ACE menu, teleport to it, see what to check, and mark it passed or failed.
- **Static check.** `python tools\static_check.py --import <file>` checks an import without starting the game.

---

## 10. FAQ

### Setup

**Do I need Campaign Core and an import file?**
No. Without Campaign Core every module uses its Eden values, which is a complete setup on its own. You only need
Campaign Core and `rw_import.txt` to create systems from a file, override settings, or use `#rwexport`.

**Do I have to use a particular map?**
No. RW_2 works on any map. The test mission and examples use Tien Giang. Grids in the import are 8-digit grids of the
map you're on.

**Do players need the mod, or just the server?**
Everyone needs it, and the same version. Many features run on each player's machine (ACE actions, player options,
radio, disguise, persistence restore), and the `rw_objects` items have to exist everywhere.

**Is ACRE required?**
No. Only the Radio module needs it, and without ACRE that module does nothing. Everything else works with any radio
mod or none.

**Does it work on a dedicated server with headless clients?**
Yes. Systems run on the server. AI Tweaks and similar features also apply on headless clients. Admin commands check
your admin status on the server.

### The import file

**Chat says "Campaign ID is 'X', module expects 'Y'."**
The `campaignId` in the import header doesn't match the Campaign Core module's **Campaign ID** attribute. They must be
identical, including case.

**Chat says "Map is 'X', current map is 'Y'."**
The header `map` must be the world name of the map the mission is on, for example `rtbf_tien_giang`, not the map's
display name.

**Chat says "Import file 'rw_import.txt' not found in mission folder."**
The file must be named exactly `rw_import.txt` and sit next to `mission.sqm`. Watch out for Windows hiding extensions
and saving it as `rw_import.txt.txt`. If the mission is a PBO or on a server, the file has to be inside it.

**Chat says the import file "is empty or is not valid array text".**
The file has a syntax error. Look for:
- a missing `,` between two entries;
- a `;` between entries;
- an unclosed bracket or quote;
- a comment (`//` or `/* */`). The file is pure data, so comments are not allowed.

`python tools\static_check.py --import <file>` finds it faster.

**Chat says "Instruction type 'X' is not supported by this mission."**
The `type` is misspelled or doesn't exist. Types are case-sensitive: `footPatrol`, not `FootPatrol`. See the
[instruction types](#instruction-types) table.

**An instruction was skipped because of its grid.**
Grids must be 8 digits **in quotes**, with leading zeros (`"03070712"`), and inside the map. A number without quotes
loses its leading zeros.

**My settings section does nothing.**
The matching module must be placed in Eden. A settings section only replaces the values of a placed module.

**Can two systems share an ID?**
No. IDs are unique across the whole mission because all results share one table. The second one is refused with a
warning.

**I placed two Campaign Core modules.**
Only the first is used, and you'll get a warning. Delete the extra one.

### Playing

**Nothing spawns.**
Most systems wait for the trigger side (default `west`) to come within the trigger radius. Check that the players are
on that side and that the system's active time (day, night, both) matches. Place a Debug module to see the trigger
radii on the map. Players flying above the trigger height count only through the air trigger radius, and only for
the systems that have one.

**The HVT, POW or Brightlight objective didn't appear.**
These objectives are skipped when the mission has no Home Base. Add a Home Base module or a `homeBase` instruction.

**How do players complete an HVT or POW objective?**
Restrain the person with ACE handcuffs and bring them alive and still handcuffed into the Home Base turn-in radius.

**Players turned in a film roll, soil cans or a blackbox but nothing happened.**
They have to use **Turn in intel** at an Intel Turn-In or inside a Home Base's exclusion radius. The item must belong to an objective that isn't complete yet.
Extra items count as ordinary intel.

**"Your uniform, vest and pack are full, so the photo was not kept."**
A new film roll needs a little room in the uniform, vest or pack. How much the player carries in total doesn't matter.
(Up to 0.9.34 a player carrying more than about 100 lb was also refused, even with an empty pack.)

**A photo of the objective didn't count.**
The message after the photo says why when distance or foliage is the only problem:

- **"The objective is too far away. Move closer."** The target can be made out in the picture, but it is farther than the
  objective's photo distance (150 m by default). Zooming in doesn't extend that distance.
- **"There is too much foliage in front of the objective."** Up to six trees, bushes or other plants in front of the
  target are fine. Behind more than that, find a clearer line.
- **"Nothing of note in this photo."** No objective is in the picture, or a building, a vehicle, a rock or the ground hides
  it.

Recon photos are stricter: enemy troops and vehicles hidden by foliage are not recorded.

**The film roll of a Photograph objective was lost.**
Photograph the site again. This works once no living player carries the roll that shows it. If the old roll turns up
first, turning it in still completes the objective.

**Enemy AI ignore me.**
If a Covert Disguise module is placed, some headgear makes you count as a civilian. Take it off, or check the module's
headgear list.

**How does RON work?**
The group leader uses the ACE self action **RON Here?** and confirms. Everyone in the group is saved where they stand,
with their gear. Anyone in a vehicle, in water or in the air isn't saved. Next session everyone starts at their slot. The
leader uses **Move Team to RON?** and confirms, and each member with a save goes back to their spot with that gear. A
save is used once, even if that player died earlier in the session. A save nobody moves to is gone after that session.
A player who dies loses the RON set in the same session. An admin can clear a save with `#rwwipe <name>` or the ACE action.

### Exporting

**`#rwexport` says it requires being logged in as admin.**
Log in with `#login <password>`. Voted admins can't export. In single player or as the host you already count as admin.

**`#rwexport` says RW Core is not active.**
The mission has no Campaign Core module.

**I closed the mission before exporting.**
Look in the server's RPT: with Campaign Core placed, the server keeps writing the export there as `RW EXPORT` lines, and
the newest complete copy is the one to use (see [Export the results](#7-export-the-results)). Results from the last
seconds may be missing, and a server started with `-noLogs` has no RPT, so type `#rwexport` before ending the mission.

**Should I export more than once?**
You can. Each export shows the whole session so far. Use the last one.

### Mission making

**Where are the settings for each module documented?**
In Eden: every attribute has a tooltip. For the import file, copy the instruction for that type from
[`examples/rw_import_test_all.txt`](../examples/rw_import_test_all.txt) and change the values.

**Can I see what a system will do before running a whole campaign?**
Yes. Use the [RW Test mission](../missions/RW_Test.rtbf_tien_giang/README.md) to spawn it on demand, or place its
module in a small test mission with a Debug module.

**What are the RW Indexing modules for?**
They scan the map (roads, rivers, buildings, fields, flat ground) and copy the data to the clipboard for the campaign
planning app. Composition Grabber captures compositions. Run them in single player and leave them out of real
missions.
