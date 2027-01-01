/*
    Creates the intel turn-in _id, marks _objects as the places to use it, records the initial export result and
    returns the turn-in's tracked hashmap. The caller has already claimed the ID. Server only. Shared by Intel
    Turn-In and Home Base. _base is the Home Base's tracked hashmap, or empty for a standalone Intel Turn-In; with a
    base, RW_fnc_itReport writes the turn-in into its homeBase row. Only a base may have no objects, because its
    players also have the self-action from RW_fnc_hbTurnIn.
*/
params [
    ["_id", "", [""]],
    ["_pos", [], [[]]],
    ["_objects", [], [[]]],
    ["_debug", false, [false]],
    ["_base", createHashMap, [createHashMap]]
];

if (!isServer || {_objects isEqualTo [] && {count _base == 0}}) exitWith {};

private _point = createHashMapFromArray [
    ["id", _id],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["itemsTotal", 0],
    ["turnIns", []],
    ["debug", _debug],
    ["base", _base]
];

{
    _x setVariable ["RW_intelTurnIn_point", _point];
    // Public so the class-based action shows only on turn-in objects, not on every object of the same class.
    _x setVariable ["RW_intelTurnIn", true, true];
    // Class-based and keyed by class: a per-object JIP message can reach a client before the object does.
    [typeOf _x] remoteExec ["RW_fnc_itAction", 0, format ["RW_intelTurnIn_%1", toLower typeOf _x]];
} forEach _objects;

// Recon photos are on in every RW mission (RW Core and Photograph turn them on too); with Debug this logs them.
[_debug] call RW_fnc_phReconEnable;

[_point] call RW_fnc_itReport;

_point
