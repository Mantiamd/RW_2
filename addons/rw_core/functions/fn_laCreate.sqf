/*
    Starts Land Animals. Server only.

    Deviation: there is no laSpawn and no laReport. The animals are scenery. The ID is still claimed so it cannot
    collide with a system that does report. One instance covers the whole map, so a second one warns and returns
    before claiming. The position is the instruction anchor and is not where the animals stand.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if (!isNil "RW_la_active") exitWith {
    [format ["Land Animals '%1' was skipped because Land Animals is already running.", _id]] call RW_fnc_warn;
};

if !([_id, "Land Animals"] call RW_fnc_claimId) exitWith {};

RW_la_active = true;
RW_la_id = _id;
RW_la_settings = _settings;
RW_la_squares = createHashMap;
RW_la_sites = [];

// Built once. Each sample later looks up its surface instead of walking the config again.
private _clutter = createHashMap;
private _surfacesCfg = configFile >> "CfgSurfaces";
for "_i" from 0 to (count _surfacesCfg - 1) do {
    private _cfg = _surfacesCfg select _i;
    if (isClass _cfg) then {
        private _files = getArray (configFile >> "CfgSurfaceCharacters" >> getText (_cfg >> "character") >> "files");
        _clutter set [toLower (configName _cfg), _files apply { toLower _x }];
    };
};
RW_la_clutter = _clutter;

if (isNil "RW_la_handler") then {
    RW_la_handler = [{ [] call RW_fnc_laTick }, 5] call CBA_fnc_addPerFrameHandler;
};

if (_settings get "debug") then {
    diag_log format ["RW Land Animals '%1': covering the map from grid %2. Spacing %3 m. Show %4 m.",
        _id, [_pos] call RW_fnc_posToGrid, _settings get "animalSpacing", _settings get "animalRadius"];
};
