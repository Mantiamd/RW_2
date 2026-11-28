/*
    Hides the trees, bushes, rocks, walls and fences within a radius of where a Logistics Route truck or a Convoy
    vehicle is about to be created, so it doesn't come into the world inside one and get wrecked. Buildings stay.
    Server only; called by RW_fnc_lrSpawn and RW_fnc_cvSpawn, every time a carrier or a column comes onto the map.

    Each object comes back after _seconds, unless a vehicle is still within 8 m of it; then it tries again a minute
    later. An object that something else had already hidden is left alone, so it is never shown by this. A second
    truck near the same spot pushes the return time back instead of hiding the object twice.
*/
params [["_pos", [0, 0, 0], [[]]], ["_radius", 50, [0]], ["_seconds", 300, [0]]];

if (!isServer) exitWith {};

// "str" of a terrain object is its map id and model, which is unique on the map.
if (isNil "RW_lr_hidden") then { RW_lr_hidden = createHashMap };
private _until = time + _seconds;
private _count = 0;
{
    private _key = str _x;
    private _entry = RW_lr_hidden getOrDefault [_key, []];
    if (_entry isNotEqualTo []) then {
        _entry set [1, (_entry select 1) max _until];
    } else {
        if (!isObjectHidden _x) then {
            _x hideObjectGlobal true;
            RW_lr_hidden set [_key, [_x, _until]];
            _count = _count + 1;
        };
    };
} forEach nearestTerrainObjects [_pos, ["TREE", "SMALL TREE", "BUSH", "ROCK", "ROCKS", "WALL", "FENCE", "HIDE"], _radius, false, true];

if (isNil "RW_lr_restoring") then {
    RW_lr_restoring = true;
    // One sweep at a time; it reschedules itself while anything is still hidden.
    RW_lr_fnc_restore = {
        private _now = time;
        {
            private _key = _x;
            private _entry = RW_lr_hidden get _key;
            _entry params ["_object", "_until"];
            if (_now >= _until) then {
                if (isNull _object) then {
                    RW_lr_hidden deleteAt _key;
                } else {
                    if ((nearestObjects [_object, ["LandVehicle"], 8]) findIf { alive _x } != -1) then {
                        _entry set [1, _now + 60];
                    } else {
                        _object hideObjectGlobal false;
                        RW_lr_hidden deleteAt _key;
                    };
                };
            };
        } forEach keys RW_lr_hidden;
        if (count RW_lr_hidden > 0) then {
            [RW_lr_fnc_restore, [], 30] call CBA_fnc_waitAndExecute;
        } else {
            RW_lr_restoring = nil;
        };
    };
    [RW_lr_fnc_restore, [], 30] call CBA_fnc_waitAndExecute;
};

_count
