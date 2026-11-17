/*
    Import instruction handler for type "disableRations". Requires "id" and an 8-digit "grid". Every other setting
    is optional and falls back to its default.
*/
params [["_instruction", createHashMap, [createHashMap]]];

private _id = _instruction getOrDefault ["id", ""];
if (!(_id isEqualType "") || {(_id trim [" ", 0]) isEqualTo ""}) exitWith {
    ["A disableRations instruction has no id, so it was skipped."] call RW_fnc_warn;
};

_id = _id trim [" ", 0];

private _grid = _instruction getOrDefault ["grid", ""];
if !(_grid isEqualType "") exitWith {
    [format ["Disable Rations '%1' grid must be text such as ""04521873"", so it was skipped.", _id]] call RW_fnc_warn;
};

private _pos = [_grid] call RW_fnc_gridToPos;
if (_pos isEqualTo []) exitWith {
    [format ["Disable Rations '%1' grid '%2' is not a valid 8-digit grid on this map, so it was skipped.", _id, _grid]] call RW_fnc_warn;
};

private _settings = [_instruction, _id] call RW_fnc_drParseSettings;
if (isNil "_settings") exitWith {};

[_id, _pos, _settings] call RW_fnc_drCreate;
