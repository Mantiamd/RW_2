/*
    Records one Home Base for the export: where it is and how far its turn-in and exclusion cylinders reach. Server
    only. Every base is an intel turn-in with the same ID (RW_fnc_hbTurnIn), so the turn-in's itemsTotal and turnIns
    are written into this row instead of a separate intelTurnIn row. RW_fnc_itReport calls this when the base is set
    up and after every turn-in. hasIntelTurnIn is always true; until 0.9.34 it was false for a base with no object,
    and readers of older exports still need it.
*/
params [["_base", createHashMap, [createHashMap]], ["_point", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

[_base get "id", [
    ["type", "homeBase"],
    ["grid", _base get "grid"],
    ["turnInRadius", _base get "turnInRadius"],
    ["exclusionRadius", _base get "exclusionRadius"],
    ["height", _base get "height"],
    ["disableRations", _base get "disableRations"],
    ["referenceObject", _base get "referenceObject"],
    ["hasIntelTurnIn", true],
    ["itemsTotal", _point get "itemsTotal"],
    ["turnIns", _point get "turnIns"]
]] call RW_fnc_setResult;
