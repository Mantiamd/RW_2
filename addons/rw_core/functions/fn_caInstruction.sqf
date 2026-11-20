/*
    Import instruction handler for type "civilianActivity". Requires "id" and an 8-digit "grid" (the village centre).
    "fields" is an optional list of Field Index rows (pos, size, dir) or rectangle marker names, and "fishingSpots" an
    optional list of grids or marker names. Empty fishing spots still fish when shore is found within 500 m. Every
    other setting is optional.
*/
params [["_instruction", createHashMap, [createHashMap]]];

private _id = _instruction getOrDefault ["id", ""];
if (!(_id isEqualType "") || {(_id trim [" ", 0]) isEqualTo ""}) exitWith {
    ["A civilianActivity instruction has no id, so it was skipped."] call RW_fnc_warn;
};
_id = _id trim [" ", 0];

// A string, because a number would lose the grid's leading zeros.
private _grid = _instruction getOrDefault ["grid", ""];
if !(_grid isEqualType "") exitWith {
    [format ["Civilian Activity '%1' grid must be text such as ""04521873"", so it was skipped.", _id]] call RW_fnc_warn;
};

private _pos = [_grid] call RW_fnc_gridToPos;
if (_pos isEqualTo []) exitWith {
    [format ["Civilian Activity '%1' grid '%2' is not a valid 8-digit grid on this map, so it was skipped.", _id, _grid]] call RW_fnc_warn;
};

private _settings = [_instruction, _id] call RW_fnc_caParseSettings;
if (isNil "_settings") exitWith {};

[_id, _pos, _settings] call RW_fnc_caCreate;
