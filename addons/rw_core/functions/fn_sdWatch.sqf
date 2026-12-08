/*
    "detected" spawn mode of a Static Defense: waits until the crew side has spotted a unit of the trigger side that
    is within the "triggerRadius" setting of any of the defense's guns and no higher than the "triggerHeight"
    setting, then spawns every gun, one a second, nearest the spotted unit first. A gun with a trigger-side unit
    within the "safetyRadius" setting as its turn comes is "skipped" for the mission, so no gun appears in front of
    the enemy. Server only; run scheduled.
*/
params [["_defense", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

private _sides = [east, west, independent, civilian];
private _sideNames = ["east", "west", "independent", "civilian"];
private _crewSide = _sides select (_sideNames find (_settings get "crewSide"));
private _enemySide = _sides select (_sideNames find (_settings get "triggerSide"));
private _radius = _settings get "triggerRadius";
private _height = _settings get "triggerHeight";
private _threshold = _settings get "detectionThreshold";
private _detectAi = _settings get "detectAi";
private _guns = _defense get "guns";
private _positions = _guns apply { (_x get "site") select 0 };

// The jitter keeps several defenses from sweeping, and so from spawning, on the same tick.
sleep (random 4);

private _spotted = objNull;
while { isNull _spotted } do {
    // Checked every few seconds rather than every frame: a gun appearing a moment late is never noticed.
    sleep (4 + random 2);

    // A side's knowsAbout is what the whole side knows, so one check per enemy replaces scanning every crew-side
    // unit against every enemy.
    private _near = (if (_detectAi) then { allUnits } else { allPlayers }) select {
        alive _x
        && {(side group _x) isEqualTo _enemySide}
        && {((getPosATL _x) select 2) <= _height}
        && {!(_x getVariable ["RW_cd_disguised", false])}
        && {
            private _unit = _x;
            (_positions findIf { _unit distance2D _x <= _radius }) != -1
        }
    };
    private _index = _near findIf { (_crewSide knowsAbout _x) >= _threshold };
    if (_index != -1) then { _spotted = _near select _index };
};

if (_settings get "debug") then {
    diag_log format ["RW Static Defense '%1': %2 spotted at grid %3, spawning %4 guns.",
        _defense get "id", name _spotted, [getPosATL _spotted] call RW_fnc_posToGrid, count _guns];
};

// One gun a second, nearest the spotted unit first. Spawning a whole layout in one burst (composition, crew and
// hideObjectGlobal terrain clearing for every gun) floods every client with network updates; in Recondo Wars it
// caused 1-3 seconds of desync the moment a Quick Reaction AA layout tripped.
private _spottedPos = getPosATL _spotted;
private _order = [_guns, [], { ((_x get "site") select 0) distance2D _spottedPos }, "ASCEND"] call BIS_fnc_sortBy;

private _safety = _settings get "safetyRadius";
{
    if (_forEachIndex > 0) then { sleep 1 };

    // Taken again for each gun: the enemy keeps moving while the spawn is staggered.
    private _enemies = allUnits select { alive _x && {(side group _x) isEqualTo _enemySide} };
    private _pos = (_x get "site") select 0;
    if ((_enemies findIf { _x distance2D _pos <= _safety }) != -1) then {
        _x set ["state", "skipped"];
        [_defense] call RW_fnc_sdReport;
    } else {
        [_defense, _settings, _x] call RW_fnc_sdSpawn;
    };
} forEach _order;
