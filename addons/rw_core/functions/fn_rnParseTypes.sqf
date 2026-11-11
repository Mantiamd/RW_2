/*
    Converts a list of road type words to getRoadInfo map types. Accepts trail, track, road, mainroad and hidden
    in any case, with or without spaces, because Eden lists are split on spaces and "main road" would break apart.
*/
params [["_list", [], [[]]], ["_context", "", [""]]];

// HIDE roads are real, AI-drivable roads that the terrain maker chose not to draw on the map.
private _names = createHashMapFromArray [
    ["trail", "TRAIL"],
    ["track", "TRACK"],
    ["road", "ROAD"],
    ["mainroad", "MAIN ROAD"],
    ["hidden", "HIDE"]
];

private _types = [];
{
    private _type = _names get (toLower ((_x splitString " ") joinString ""));
    if (isNil "_type") then {
        [format ["%1 road type '%2' is not one of trail, track, road, mainroad or hidden, so it is ignored.", _context, _x]] call RW_fnc_warn;
    } else {
        _types pushBackUnique _type;
    };
} forEach _list;

_types
