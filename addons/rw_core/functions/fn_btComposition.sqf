/*
    Pulls trap entries out of a parsed composition and, when _place is true, plants each one at its offset.
    Returns the remaining object entries, so the real HVT or POW site can spawn the huts without the mines.
    A dry hole passes _place true. A completed site passes false, the same as the trap ring. The mines count on
    the parent objective. Server only.
*/
params [
    ["_entries", [], [[]]],
    ["_pos", [0, 0, 0], [[]]],
    ["_dir", 0, [0]],
    ["_owner", createHashMap, [createHashMap]],
    ["_label", "", [""]],
    ["_place", false, [false]],
    ["_triggerSide", "west", [""]]
];

private _split = [_entries] call RW_fnc_btSplit;
_split params ["_objects", "_traps"];
if (!_place || {_traps isEqualTo []} || {!isServer}) exitWith { _objects };

private _cos = cos _dir;
private _sin = sin _dir;
private _placed = 0;
{
    _x params ["_class", "_offset", "_entryDir"];
    _offset params ["_dx", "_dy", "_dz"];
    if !(isClass (configFile >> "CfgVehicles" >> _class)) then {
        [format ["%1 composition trap '%2' does not exist, so it was not placed.", _label, _class]] call RW_fnc_warn;
    } else {
        // Same rotation as RW_fnc_spawnComposition, so a trap sits where the composition drew it.
        private _trapPos = [(_pos select 0) + _dx * _cos + _dy * _sin, (_pos select 1) - _dx * _sin + _dy * _cos, _dz];
        private _mine = [_class, _trapPos, _dir + _entryDir, _owner, "trapsDetonated", "trapsDisarmed", _triggerSide] call RW_fnc_btMine;
        if (isNull _mine) then {
            [format ["%1 could not place composition trap '%2'. Another trap is already within 2 m.", _label, _class]] call RW_fnc_warn;
        } else {
            _placed = _placed + 1;
        };
    };
} forEach _traps;

_owner set ["trapsPlaced", (_owner getOrDefault ["trapsPlaced", 0]) + _placed];
_objects
