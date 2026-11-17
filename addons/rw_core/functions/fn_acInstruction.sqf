/*
    Import instruction handler for type "aiCrew". Requires "id" and an 8-digit "grid". vehicles names the Eden
    objects. Every other setting is optional and falls back to its default.
*/
params [["_instruction", createHashMap, [createHashMap]]];

private _id = _instruction getOrDefault ["id", ""];
if (!(_id isEqualType "") || {(_id trim [" ", 0]) isEqualTo ""}) exitWith {
    ["An aiCrew instruction has no id, so it was skipped."] call RW_fnc_warn;
};

_id = _id trim [" ", 0];

private _grid = _instruction getOrDefault ["grid", ""];
if !(_grid isEqualType "") exitWith {
    [format ["AI Crew '%1' grid must be text such as ""04521873"", so it was skipped.", _id]] call RW_fnc_warn;
};

private _pos = [_grid] call RW_fnc_gridToPos;
if (_pos isEqualTo []) exitWith {
    [format ["AI Crew '%1' grid '%2' is not a valid 8-digit grid on this map, so it was skipped.", _id, _grid]] call RW_fnc_warn;
};

private _settings = [_instruction, _id] call RW_fnc_acParseSettings;
if (isNil "_settings") exitWith {};

[_id, _pos, _settings] call RW_fnc_acCreate;
