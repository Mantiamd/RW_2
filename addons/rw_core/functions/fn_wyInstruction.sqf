/*
    Import instruction handler for type "waterwayAmbush". Requires "id" and an 8-digit "grid" in the river; every
    other Waterway Ambush setting is optional and falls back to its default. A grid on the bank is moved onto the
    water by RW_fnc_wyCreate.
*/
params [["_instruction", createHashMap, [createHashMap]]];

private _id = _instruction getOrDefault ["id", ""];
if (!(_id isEqualType "") || {(_id trim [" ", 0]) isEqualTo ""}) exitWith {
    ["A waterwayAmbush instruction has no id, so it was skipped."] call RW_fnc_warn;
};
_id = _id trim [" ", 0];

// A string, because a number would lose the grid's leading zeros.
private _grid = _instruction getOrDefault ["grid", ""];
if !(_grid isEqualType "") exitWith {
    [format ["Waterway Ambush '%1' grid must be text such as ""04521873"", so it was skipped.", _id]] call RW_fnc_warn;
};

private _pos = [_grid] call RW_fnc_gridToPos;
if (_pos isEqualTo []) exitWith {
    [format ["Waterway Ambush '%1' grid '%2' is not a valid 8-digit grid on this map, so it was skipped.", _id, _grid]] call RW_fnc_warn;
};

private _settings = [_instruction, _id] call RW_fnc_wyParseSettings;
if (isNil "_settings") exitWith {};

[_id, _pos, _settings] call RW_fnc_wyCreate;
