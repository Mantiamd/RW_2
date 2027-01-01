# RW_2: Recondo Wars Campaign Framework

RW_2 is an Arma 3 mod for persistent, Vietnam-era recon campaigns. It gives mission makers more than 60 Eden modules:
enemy patrols, ambushes, trackers, convoys, objectives to destroy or rescue, living villages, ambience, player
persistence and admin tools. Every system can also be driven from one data file, `rw_import.txt`, so a campaign
planner can lay out each mission without opening Eden.

Systems report what happened during the session: what was destroyed, who was rescued, losses on each side, where
contact was made, and what intel was turned in. An admin exports all of it in game with `#rwexport`. The campaign
backend reads that export and writes the next day's import, so the war carries over from one session to the next.

```
 Backend / planner ──► rw_import.txt ──► Arma 3 + RW_2 ──► #rwexport ──► Backend / planner
        ▲                                                                       │
        └──────────────────────────── next cycle ◄──────────────────────────────┘
```

**[Read the User Guide](docs/USER_GUIDE.md)** for step-by-step setup, the import file, running a session, carrying a
campaign forward, and the FAQ.

---

## Highlights

- **One system, two ways to place it.** Every gameplay system can be placed in Eden or created by an import
  instruction (40 instruction types), and every mission-wide settings module can be overridden from the import. Both
  routes go through the same settings checks and the same code.
- **Persistent campaigns.** Objectives remember their state between cycles. A site destroyed yesterday spawns already
  destroyed, a rescued POW does not come back, and players return where they left off with the gear they had.
- **Spawns on demand.** Most systems stay dormant until the trigger side comes near, so a map can hold hundreds of
  sites without the AI cost.
- **Detailed results.** Systems report detections, losses, kills, contact grids, who completed what and when, and
  what intel was handed in.
- **Built for the setting.** Footprint trackers with dogs, river ambushes with B40 gunners, booby-trapped trails,
  disguised couriers, death cards and rigged "Eldest Son" ammunition.
- **Multiplayer-safe.** Runs on dedicated servers and headless clients. Admin actions are checked on the server.
- **Mission maker friendly.** Problems are reported in chat and the RPT with the system and ID that caused them, and a
  single Debug module draws every system's state on the admin's map.

---

## Requirements

| Required | Notes |
| --- | --- |
| [CBA_A3](https://steamcommunity.com/workshop/filedetails/?id=450814997) | |
| [ACE3](https://steamcommunity.com/workshop/filedetails/?id=463939057) | Interaction menu, captives, explosives, medical, arsenal, spectator, field rations, fast roping |
| S.O.G. Prairie Fire (Creator DLC) | |
| Unsung Redux | |
| Quyet Thang | NLF and PAVN 1965/1968 factions and civilians |

| Optional | Used by |
| --- | --- |
| ACRE2 | The Radio module (battery drain, reaction patrols). Without ACRE the Radio module does nothing. |
| LAMBS Danger | Patrols can opt into LAMBS group reinforcement. |
| Glass | The Sensor System module, which records Glass's MINISID sensors. Without Glass it does nothing. |

RW_2 does not require a particular map. The bundled RW Test mission and the examples use Tien Giang
(`rtbf_tien_giang`).

---

## Modules and systems

Modules are grouped below by the category they appear under in Eden (Systems > Modules). Each module's attributes have
tooltips, and [`examples/rw_import_test_all.txt`](examples/rw_import_test_all.txt) has a working import instruction
for every system.

### RW Core: campaign and mission-wide settings

| Module | What it does |
| --- | --- |
| **Campaign Core** | Turns the campaign system on. Loads `rw_import.txt` from the mission folder and enables `#rwexport`. |
| **Player Options** | Player limits and quality-of-life settings: gamma and view distance caps, unit traits, camouflage, forced faces, pain sounds, body bags, notebooks. |
| **RON System** | Remain Overnight. A group leader saves the team's positions and loadouts with an ACE action, and next session moves them back there with another. Admins wipe a save with `#rwwipe`. |
| **Emplaced Munitions** | Mines and claymores placed through ACE stay armed into the next session and reconnect to their owner's clacker. |
| **Sensor System** | Glass sensors that players plant are recorded and stand again in the next session. The backend decides what each one picked up. |
| **Remains** | Players' bodies and body bags left in the field stay there between sessions until they are brought to a Home Base. |
| **AI Tweaks** | Skill profiles for the AI of a side, on the server and headless clients. |
| **Smarter AA** | Static AA crews hear aircraft coming, fire blind through the canopy with lead, and reach farther than the normal AI. |
| **Ignore Aircraft** | Ground AI ignore fast or high aircraft so they keep to their waypoints. Low and slow aircraft are still targets. |
| **Eldest Son** | Players plant rigged rounds. Each one raises the chance that an enemy's rifle blows up the first time he fires. |
| **Psychological Warfare** | Death cards left on enemy dead lower that side's courage once enough have been planted. |
| **Radio** | ACRE team radios drain batteries, and long transmissions can bring a reaction patrol or hunters. |
| **Time, Date & Weather** | Weather presets plus calendar date and time of day, carried from cycle to cycle. Synced objects get an ACE weather menu. |
| **Area Arsenal** | An ACE arsenal action on a synced box, available to players inside the area. |
| **JIP** | Players inside the area can teleport to their group leader, and new joiners can do it from anywhere for a short time. |
| **Home Base** | Where captured HVTs and POWs are extracted. Radio calls there don't draw patrols and players leave no tracks. Players inside don't get hungry or thirsty (can be turned off). Players turn in intel, film and samples with an ACE self-action anywhere inside it. |
| **ACE Spectator** | A terminal object that opens ACE spectator with set camera limits. |

### RW Systems: enemy activity, intel and informants

| Module | What it does |
| --- | --- |
| **Area Patrol** | A patrol that wanders an area once the trigger side comes near. |
| **Foot Patrol** | A patrol that walks the nearest trail, out and back or as a loop. Cached by default: it keeps walking off the map while no player is near. |
| **Static Defense** | Crewed static weapons at listed grids. AA crews can engage aircraft at range. |
| **Near Ambush** | A prone ambush line that appears across or alongside the path of players on foot. Springs with a whistle by day or a trip flare at night. |
| **Waterway Ambush** | A riverbank ambush on boats, with a B40 gunner firing at the lead boat. |
| **Booby Trap Area** | Punji pits, toe-poppers, tripwire frags and trip flares scattered when players approach. |
| **Tracker** | Trackers, sometimes with a dog, who follow the footprints of the nearest group on foot. |
| **Reinforcements** | Hunting parties that spawn behind enemy units that spotted the players, then follow their tracks in waves. |
| **Mounted QRF** | A vehicle column that drives to a spotted group and dismounts to assault. |
| **Logistics Route** | An overnight supply chain from map edge to map edge, with boats, trucks, disguised porters, stashes and drop points. Deliveries are credited to the nearest Destroy or Camp. |
| **Covert Disguise** | Players in listed headgear count as civilians until they fire or are recognised up close. |
| **Bad Civi** | Men who look unarmed until players come close, then may draw a pistol. |
| **Intel Turn-In** | An object where players hand in intel items with an ACE action, for use away from a Home Base. Every turn-in is reported. |
| **Kit Carson** | A paid informant with a branching ACE conversation. Tips can name objective IDs and grids. |
| **Civilian Activity** | A living village. Residents sleep at home and work the fields or fish by day, light their homes at night, and can be questioned for vague intel. |

### RW Objectives

Objectives report a status (`pending`, `spawned`, `engaged`, then completed or `failed`), who completed them and when,
and the defenders' losses and kills. Depending on the type they can add booby-trap rings, hidden bad civis, smell
hints for players who get close, and (HVT and POW) decoy sites.

| Module | Players must... |
| --- | --- |
| **Destroy** | Destroy a target object at a guarded site. |
| **Destroy Comms** | Destroy a radio tower or radio. This also silences nearby Reinforcements zones. |
| **Photograph** | Photograph a target with the SOG camera and turn the film in. Photos of enemy troops, vehicles and dead also count as recon photos. |
| **Soil Sample** | Collect soil in tin cans inside an area and turn the cans in. |
| **SR71 Blackbox Recovery** | Find the MADAR blackbox near a crashed SR-71 and turn it in. |
| **Brightlight** | Rescue a downed pilot (F-100, F-4, A-1, UH-1, UH-1B or C-1A) who crawls away from enemy search parties. |
| **HVT** | Capture a high value target, possibly hidden among decoy sites, and bring him to a Home Base. |
| **POW** | Free one or more prisoners and bring them to a Home Base. |
| **POO Site** | Find and destroy an artillery piece or mortar that is shelling a target grid. |
| **Mobile Mortar Crews** | Hunt a three-man mortar team that keeps moving between firing positions. |
| **Mobile AA Crews** | Hunt an AA gun crew that fires at aircraft it detects, then packs up and moves 30 seconds after it opens fire. |
| **Wiretap** | Tap a telephone line, come back later to retrieve the tap, and turn in the intel. |

Also in this category, with no completed state (they report what happened and the backend decides what it means):

| Module | What it does |
| --- | --- |
| **Convoy** | A convoy driving a planned road route. Cached by default: it keeps driving off the map while no player is near. Reports arrivals, losses and contacts. |
| **Boat Route** | A column of boats following a river route. Cached by default: it keeps moving off the map while no player is near. Reports arrivals, losses, stuck columns and contacts. |
| **Camp** | A small enemy camp whose sentries sit around a fire until alerted. |
| **Generic Objective** | A guarded site with nothing to complete. |

### RW Ambience

| Module | What it does |
| --- | --- |
| **Waterway Ambience** | Civilian boats on river lanes, plus water buffalo and seagulls along the banks. |
| **Civilian Traffic** | Civilian vehicles driving in an area or along a planned route. |
| **Civilian Trail Patrol** | A small group of unarmed civilians walking the nearest trail, like a Foot Patrol that never fires. Cached by default. |
| **Ambient Sound** | A wildlife sound, such as monkey calls, when the trigger side enters an area. |
| **Land Animals** | Chickens and goats on farmland and dog packs in the jungle, map-wide, near players. |

### RW QOL

| Module | What it does |
| --- | --- |
| **Side Chat Control** | Blocks vanilla text, markers or voice per side and channel. ACRE is not affected. |
| **AI Crew** | Boat drivers can request AI door gunners from the ACE menu. |

### RW Admin Tools

| Module | What it does |
| --- | --- |
| **Debug** | Turns on debug for every RW system: RPT logging plus map markers for sites, routes, triggers and tracker trails. Admins toggle the markers with `#rwdebug`. |
| **Performance Monitoring** | Live frame rate, AI, script and RW system counts for the server and each headless client (`#rwperf`). |

### RW Indexing: developer tools

These modules scan the map and copy the data to the clipboard for the campaign planning app. Use them in single player
or a hosted session, and remove them from real missions.

**Map Index** (all scans in one pass), **Road Network Export**, **Water Network Export**, **Building Index**,
**Field Index**, **Flat Area Tool**, and **Composition Grabber** (captures an Eden-built composition as data for an
objective's Composition field).

### RW Objects (`rw_objects` addon)

Inventory items and matching ground objects that systems use as intel and mission props: enemy maps, ledgers, officer
ID cards, infiltration cards, journal pages, cassette tapes, 35 mm film, tin cans for soil samples, PRC-77 batteries,
death cards, Eldest Son rounds and the SR-71 MADAR box. A dropped item turns into its physical object on the ground and
can be picked up again. Made by TheDUDE.

### RW Characters (`rtbf_campaign_*` addons)

65 period characters with their own faces, made for RW_2 by TheDUDE: US advisors, South Vietnamese LDNN frogmen and
PRU, and young, middle-aged and older Vietnamese civilians. LDNN, PRU and advisors also have a camouflage-paint face.
The faces are meant for named people such as HVTs and POWs, and for players. They are never handed out at random.
Use the class name in the HVT module's **HVT face** setting, the Brightlight module's **Pilot face**, the **Forced faces** list in Player Options, or `setFace`.
**[Every character and face class name](docs/CHARACTERS.md)**.

---

## Admin chat commands

| Command | Who | What it does |
| --- | --- | --- |
| `#rwexport` | Logged-in admin | Opens the campaign export in a copyable text box and writes it to the server RPT. The server also keeps an automatic copy there (`RW EXPORT` lines). |
| `#rwdebug` | Logged-in admin | Shows or hides RW debug markers on your own map. |
| `#rwperf` / `#rwperf snap` | Logged-in admin | Live performance view, or a one-off snapshot. |
| `#rwwipe <name or UID>` | Logged-in admin | Deletes one player's RON save. |

When you play alone or host the session yourself, you already count as admin. The Debug, Performance and RON wipe
commands are also in the ACE self-interaction menu.

---

## Repository layout

| Path | Contents |
| --- | --- |
| [`addons/rw_core/`](addons/rw_core/) | The framework: module configs (`config.cpp`), all scripts (`functions/`), sounds and UI. |
| [`addons/rw_objects/`](addons/rw_objects/) | Intel and prop items, models and textures. |
| `addons/rtbf_campaign_*/` | Character faces, one addon per set (US advisors, LDNN, PRU, Vietnamese young, middle-aged and older). See [`docs/CHARACTERS.md`](docs/CHARACTERS.md). |
| [`examples/`](examples/) | Example `rw_import.txt` files: `rw_import_test_all.txt` covers every system, and smaller files show single systems. The `*_map_index` folders hold the map indexes the static check reads map sizes from. |
| [`missions/RW_Test.rtbf_tien_giang/`](missions/RW_Test.rtbf_tien_giang/) | The RW Test mission for trying every system in game. |
| [`tools/`](tools/) | Build, dev-link, static check, unattended test runner and RPT summary scripts. |
| `mod.cpp` | Mod metadata and the RW_2 version. |

---

## Development

- **Build:** `powershell -ExecutionPolicy Bypass -File tools\build.ps1` packs every addon into `..\Finished\RW_2`. It
  needs Arma 3 Tools installed and Steam running.
- **Live editing:** `tools\dev-link.ps1` links the source into your Arma install and the test mission into your
  profile, so a game started with `-filePatching` loads the loose scripts.
- **Static checks:** `python tools\static_check.py` runs the checks that need no game in a few seconds.
  `--import <file>` checks a single import file, with its grids checked against the size of the map in its header. A map
  without an index in `examples/` gets a warning and is checked against Tien Giang's size.
- **In-game testing:** the [RW Test mission](missions/RW_Test.rtbf_tien_giang/README.md) spawns any system on demand,
  shows what to check for each one, and records a verdict.
- **Unattended runs:** `tools\test-run.ps1` plays the test catalog or an import file in Arma without anyone at the
  keyboard, in single player or, with `-Dedicated`, on a local dedicated server. [tools/TEST_HARNESS.md](tools/TEST_HARNESS.md) is the contract for tools that drive it.
- **Before a release:** run the list in [tools/RELEASE_TESTS.md](tools/RELEASE_TESTS.md). It takes about 2 hours of Arma time.
- **Versioning:** `mod.cpp` `version` and `rwVersion` in `addons/rw_core/config.cpp` must match. Bump them whenever an
  instruction type, a setting, or an export or import field changes. The export includes `rwVersion`, so the backend
  knows which format it is reading.

---

## Credits

Author: **GoonSix**

**TheDUDE** made the characters and objects in RW_2:

- **RW Characters** (`rtbf_campaign_*`): all 65 characters and their 90 faces. The addons keep his `rtbf_` names in
  his honour.
- **RW Objects** (`rw_objects`): the intel and prop items and their ground objects, with their models and textures.
  These are the enemy maps, ledgers, officer ID cards, infiltration cards, journal pages, cassette tapes, film rolls,
  tin cans, PRC-77 batteries, death cards, Eldest Son rounds and the SR-71 MADAR box.
