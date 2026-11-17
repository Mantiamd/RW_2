/*
    Converts building type words to nearestTerrainObjects types. Accepts the words below in any case.
    Returns the engine types, dropping anything it does not recognise after a warning.
*/
params [["_list", [], [[]]], ["_context", "", [""]]];

private _names = createHashMapFromArray [
    ["house", "HOUSE"],
    ["building", "BUILDING"],
    ["church", "CHURCH"],
    ["chapel", "CHAPEL"],
    ["fuelstation", "FUELSTATION"],
    ["hospital", "HOSPITAL"],
    ["ruin", "RUIN"],
    ["bunker", "BUNKER"],
    ["fortress", "FORTRESS"],
    ["lighthouse", "LIGHTHOUSE"],
    ["watertower", "WATERTOWER"],
    ["quay", "QUAY"],
    ["viewtower", "VIEW-TOWER"]
];

private _types = [];
{
    private _type = _names get (toLower ((_x splitString " ") joinString ""));
    if (isNil "_type") then {
        [format ["%1 building type '%2' is not recognised, so it is ignored.", _context, _x]] call RW_fnc_warn;
    } else {
        _types pushBackUnique _type;
    };
} forEach _list;

_types
