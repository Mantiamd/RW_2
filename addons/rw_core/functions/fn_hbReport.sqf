/*
    Records one Home Base for the export: where it is and how far its turn-in and exclusion cylinders reach. Server
    only. A base with an intel turn-in object shares its ID with that turn-in, so the turn-in's itemsTotal and
    turnIns are written into this row instead of a separate intelTurnIn row. RW_fnc_itReport calls this with the
    turn-in point after every turn-in.
*/
params [["_base", createHashMap, [createHashMap]], ["_point", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

private _hasIntel = count _point > 0;
private _result = [
    ["type", "homeBase"],
    ["grid", _base get "grid"],
    ["turnInRadius", _base get "turnInRadius"],
    ["exclusionRadius", _base get "exclusionRadius"],
    ["height", _base get "height"],
    ["disableRations", _base get "disableRations"],
    ["referenceObject", _base get "referenceObject"],
    ["hasIntelTurnIn", _hasIntel]
];

if (_hasIntel) then {
    _result pushBack ["itemsTotal", _point get "itemsTotal"];
    _result pushBack ["turnIns", _point get "turnIns"];
};

[_base get "id", _result] call RW_fnc_setResult;
