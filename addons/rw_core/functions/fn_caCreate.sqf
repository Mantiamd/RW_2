/*
    Sets up one Civilian Activity village and records its initial export result. Server only.

    Create finds the homes, up to the fishing object count of shore sites within 500 m, the farmland within 1 km, and plans the residents (RW_fnc_caAssign). The units themselves come and go with the
    players: one shared handler (RW_fnc_caTick) spawns a village's residents when the trigger side comes near and
    deletes them when it leaves. RW_fnc_spawnScheduler cannot do that, because it only waits for its groups to die
    and never takes a spawned group back, so this system has no caSpawn cycle driven by it, the same reason Civilian
    Traffic's random zone has none.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Civilian Activity"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 0, format ["Civilian Activity '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

private _label = format ["Civilian Activity '%1'", _id];

private _homes = [_pos, _settings get "radius"] call RW_fnc_caHomes;
// Nobody lives, works or fishes inside a Home Base's exclusion area. Bases exist by now: import Home Bases are created
// before every other instruction, and the Home Base module runs first (functionPriority 0).
private _inBase = { !([_this] call RW_fnc_hbOutside) };
private _homesIn = { (getPosATL (_x get "building")) call _inBase } count _homes;
if (_homesIn > 0) then {
    _homes = _homes select { !((getPosATL (_x get "building")) call _inBase) };
    [format ["%1 left out %2 home(s) inside a Home Base area.", _label, _homesIn]] call RW_fnc_warn;
};
if (_homes isEqualTo []) exitWith {
    [format ["%1 found no homes within %2 m outside a Home Base area, so it was skipped.", _label, _settings get "radius"]] call RW_fnc_warn;
};

private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));

// Shore spots are added to any the mission gave, so a village with no markers still fishes when water is near.
// The scan is skipped when nobody fishes and no boats are wanted.
private _shore = [];
if (((_settings get "fishermanShare") > 0) || {_settings get "spawnFishingObjects"}) then {
    _shore = [_pos, 500, _settings get "fishingObjectCount"] call RW_fnc_caShore;
    _shore = _shore select { !(_x call _inBase) };
};
_settings set ["spots", ((_settings get "spots") + _shore) select { !(_x call _inBase) }];

// Farmland within 1 km, added to any fields the mission already gave. Workers and field objects both need them.
if (((_settings get "fieldWorkerShare") > 0) || {_settings get "spawnFieldObjects"}) then {
    _settings set ["fields", (_settings get "fields") + ([_pos, 1000] call RW_fnc_caFields)];
};
// A field whose centre is inside a base is dropped. One across the edge stays, and points in it are drawn outside
// the base (RW_fnc_caWork, RW_fnc_caObjects).
_settings set ["fields", (_settings get "fields") select { !((_x get "pos") call _inBase) }];

private _village = createHashMapFromArray [
    ["id", _id],
    ["settings", _settings],
    ["centre", _pos],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["side", _side],
    ["shore", _shore],
    ["reachable", createHashMapFromArray [[_id, true]]],
    ["combatAt", -1e9],
    ["lit", []],
    ["homeMarkers", _homes apply { getPosATL (_x get "building") }],
    ["active", false],
    ["group", grpNull],
    ["civiliansKilled", 0],
    ["killsBySide", createHashMap],
    ["killsByJob", createHashMap],
    ["conversations", 0],
    ["refused", 0],
    ["intelGiven", []],
    ["events", []]
];

// Residents are planned after the shore is merged in, because a fisherman needs a spot to exist at all.
_village set ["residents", [_settings, _homes] call RW_fnc_caAssign];

// Without a workplace a job gets no residents, so a typo in the fields or spots is worth telling the mission maker about.
if ((_settings get "fieldWorkerShare") > 0 && {(_settings get "fields") isEqualTo []}) then {
    [format ["%1 has no fields, so nobody works the land there.", _label]] call RW_fnc_warn;
};
if ((_settings get "fishermanShare") > 0 && {(_settings get "spots") isEqualTo []}) then {
    [format ["%1 has no fishing spots, so nobody fishes there.", _label]] call RW_fnc_warn;
};
if ((_settings get "spawnFishingObjects") && {_shore isEqualTo []} && {(_settings get "fishingObjectCount") >= 1}) then {
    [format ["%1 found no shore within 500 m, so no fishing objects were placed.", _label]] call RW_fnc_warn;
};

[_village] call RW_fnc_caObjects;

if (isNil "RW_ca_villages") then { RW_ca_villages = [] };
RW_ca_villages pushBack _village;
// After the push, so the new village can be routed to the ones already created and they can be routed back.
[_village] call RW_fnc_caPaths;

[_village] call RW_fnc_caReport;

// One handler for every village. Five seconds is fine because the routine moves people over minutes, not seconds.
if (isNil "RW_ca_handler") then {
    RW_ca_handler = [{ [] call RW_fnc_caTick }, 5] call CBA_fnc_addPerFrameHandler;
};

if (_settings get "debug") then {
    private _jobs = createHashMap;
    { _jobs set [_x get "job", (_jobs getOrDefault [_x get "job", 0]) + 1] } forEach (_village get "residents");
    diag_log format ["RW Civilian Activity '%1': %2 homes, %3 residents (%4), %5 field(s), %6 fishing spot(s) of which %7 are on the shore, grid %8.",
        _id, count _homes, count (_village get "residents"), (keys _jobs) apply { format ["%1 %2", _x, _jobs get _x] }, count (_settings get "fields"), count (_settings get "spots"), count _shore, _village get "grid"];
};
