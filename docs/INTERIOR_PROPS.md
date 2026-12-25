# Interior props: design note (draft, 2026-12-20)

**Status:** not built yet. `tools/probes/interiors.sqf` gathers the measurements the build needs. No RW_2 code
changes until that probe has run.

## Goal

When a ground player comes near, add household or supply props inside buildings that are otherwise empty:

| Where | Kit | Examples | Never |
|---|---|---|---|
| Civilian Activity village homes | Civilian | sleeping mats, rice and food sacks, baskets, cooking pots, water jars, a candle, a stool or bench | weapons, ammo, crates, radios |
| Structures in objective compositions (VC sites) | VC | the civilian kit plus wooden crates, ammo boxes, a rifle stack, cans, canteens and shovels | — |

PAVN, ARVN and US kits are out of scope for now.

Terrains: RTBF Tien Giang and the six RTBF Mo Cay maps (Thanh Thoi, Co Chien, An Dinh, Nhuan Phu Tan, Dinh Thuy,
Ham Luong).

## What we furnish

**Village homes.** On all seven maps, the homes the map indexes find are almost all stock SOG huts:

- `vn_hut_01`–`08` (`hut_08` is about half of all homes on Mo Cay)
- `vn_hut_mont_01`–`05`
- `vn_hut_river_01`–`03`

Only these models are furnished. The index also calls latrines, showers and pier huts "home", so we don't trust the
role.

**Composition structures.** In the 56 RWBM library compositions, the structures with a roof are:

| Structure | Where it appears |
|---|---|
| VC shelters `Land_vn_o_shelter_01`–`06` | about 40 sites |
| Platforms `Land_vn_o_platform_01/04/06` | — |
| Huts | `destroy_1_2`, `destroy_1_8`, `pow_1_1`, `pow_1_2` |
| `LAND_uns_*` VC caches and shelters | `destroy_1_30`–`33` |
| Slum houses and sheds | HVT sites |

Bunkers, towers and trench pieces are left out: no props in fighting positions.

## Assessment of the current compositions

Taken from the 2026-12-02 copy of the library in the every-composition import. RWBM owns the library, so the build
checks what is actually spawned rather than relying on this list.

- **Most sites already have some clutter by their shelters.** For example `camp_1_2` has bedrolls, bed rags and a
  pot, and `destroy_1_6`, `_7`, `_9`, `_10` and `_13` have sacks, baskets, food sacks and canteens. So
  "only where nothing stands yet" matters, and some shelters may get nothing.
- **Some sites have no roofed structure at all**, for example `destroy_1_19`, `photograph_1_2` and `sr71_1_1`.
  They get no props.
- **Which side holds each site:**
  - HVT and POW sites are held by `O_hssn_nlf68` (VC).
  - Destroy, camp, generic, photograph, Bright Light and SR-71 sites are held by `O_hssn_pavn6` (PAVN).
  - Nothing in a composition itself says "VC". **Decided (user, 2026-12-20): PAVN-held sites get nothing for now.**
    A site is furnished only when its defenders are VC, so today that means the HVT and POW sites. The build reads
    this from the instruction's defender unit classnames, not from the composition.
- **`vn_o_ammobox_full_06` is in almost every Destroy site, probably as the target.** Kits must not use it or a box
  that looks like it, so a player can't mistake a prop for the objective.
- **Exact free floor space waits on the probe's box sizes** of each structure and of the props already standing in
  it.

## Placement rules

1. **Floor cells.** Each furnished model gets a list of floor cells in model space: roofed, at least 1.2 m
   headroom, and enclosed enough to count as inside. The probe measures these once per model. They are stored in
   the mod and placed with `modelToWorld`, so terrain huts and composition structures turned to any direction work
   the same.
2. **Free space only.** A cell is used only when:
   - no object stands on it (anything inside the building's box, terrain or mission objects, closer than its own
     size plus 0.3 m);
   - no resident bed is within 1 m. Residents already get a sleeping mat from `RW_fnc_caSleep`, so the kit never
     doubles or blocks it;
   - it is not a doorway: a cell next to a gap in the walls is skipped so the AI can walk in and out.
3. **How many:** 2–5 props in a hut, 1–3 under a small shelter, picked at random from the kit. Each building keeps
   the same random seed for the whole mission, so it looks the same every time a player comes back.
4. **Objects:** simple objects created on the server, with no simulation and no damage. A rifle stack is scenery
   only, not a usable weapon.

## Spawning

- **In:** when a living ground player of the system's trigger side is within 200 m. "Ground" uses
  `RW_fnc_cacheNear` with a height limit and no air radius, so aircraft passing over never bring props in.
- **Out:** when no such player is within 400 m. That is 200 m larger, following the existing despawn rule, so a
  player on the edge doesn't make props flicker.
- **One shared server tick** runs every 5 s for all villages and sites, not one loop per building.
- **A destroyed composition structure loses its props** and never gets them back.
- **Home Base areas:** nothing spawns inside one (the existing exclusion rule).

## Probe results (probe_interiors_ded1, 2026-12-21, dedicated, Tien Giang)

The run finished with no script errors.

**Huts.** All 16 village hut models and `pierwooden_01_hut_f` exist, and every one has roofed floor.

- Most huts have a raised main floor about 0.9–1.4 m above the model origin. The river huts' floor is at about
  3.3–3.5 m.
- Under the eaves there is a lower ring, usually the porch or ground. Only cells with an enclosure score of 6 or more
  (out of 8) count as inside, which leaves about 16–280 cells per hut. Some examples:

  | Model | Inside cells |
  |---|---|
  | `hut_08` | 27 |
  | `hut_mont_05` | 16 |
  | `hut_07` | 167 |
  | `hut_mont_02` | 278 |

- **`vn_hut_03` has no building positions** (71 on Tien Giang) and only 4 enclosed cells. It isn't a Civilian
  Activity home, so it gets no props.
- **The terrain huts are empty inside.** The first three of each model on Tien Giang hold nothing but a plant at the
  edge.

**HVT and POW structures.** All exist and have enclosed floor, except `Land_Shed_06_F` and `Land_cargo_addon02_V1_F`,
which are open-sided. In the 2026-12-02 library:

- the HVT buildings are empty inside;
- `pow_1_1`'s `Shed_06` holds the prisoner cages, so a structure with a cage in it is never furnished;
- its shelter already has food sacks, and its `hut_02` has litter and a blood trail.

**HVT and POW units stand on the buildings' building positions** (`RW_fnc_hvSpawn` and `RW_fnc_pwSpawn`), and village
residents sleep on them. So no prop goes within 1 m of any building position.

**Props.** Every shortlist class exists except `Land_vn_tableplastic_01_f`. The class listing (8,537 classes) adds:

- **Unsung village props**, which are better than anything in SOG: `uns_ricebasket1`/`2`, `uns_pot1`–`8`, `uns_pan1`,
  `uns_wok1`, `uns_ricebowl1`, `uns_bench1`/`2`, `uns_seat1` (low table), `uns_mat1`–`4` and `uns_crate1`/`2`.
  Unsung is already in the mod set: the library uses `LAND_uns_*` and Civilian Activity's default mats are `uns_mat*`.
- **SOG VC supply props:**
  - `Land_vn_pavn_ammo`, `_weapons`, `_launchers` and `_weapons_cache`
  - `Land_vn_pavn_can`, `_30_can`, `_50_can` and `_pouch`
  - `Land_vn_rubasicammo`
  - `vn_o_item_canteen_01`/`02`, `vn_o_item_shovel_01`/`02` and `vn_o_item_machete_01`
  - `vn_rpg7_prop` (B41)
- **There is no rifle rack or rifle stack prop.** The `Land_vn_pavn_weapons_stack*` classes are crate stacks 2.4–3.8 m
  across, too big for a hut.
- The `vn_o_ammobox_*` classes are arsenal crates with an inventory. The kits leave them out.

## Probe: `tools/probes/interiors.sqf`

Run with `-Mode probe -Dedicated -NoBuild` on Tien Giang. It uses no new mod code. Expected time: about 10–15 min.

It logs `RWT PROBE` lines in four parts:

1. **Structures:** whether each class exists, its model, box size, building positions, and the floor-cell survey.
2. **Tien Giang terrain huts:** count per model, `typeOf`, and what already stands inside the first three of each.
3. **Kit shortlist:** whether each prop exists, and its size.
4. **Prop listing:** every public, non-vehicle, non-man class, read from config.

**Pass:** the run finishes ("done" logged), there are no script errors from the probe, and every hut class returns
floor cells.

**Report back:** `probe.txt`, the server and client RPT errors, and the run folder.
