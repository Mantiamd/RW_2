/*
    Import instruction handler for type "staticDefense". Requires "id" and a "sites" list; every other setting is
    optional and falls back to its default. Unlike the other systems there is no "grid": each site carries its own.
*/
params [["_instruction", createHashMap, [createHashMap]]];

private _id = _instruction getOrDefault ["id", ""];
if (!(_id isEqualType "") || {(_id trim [" ", 0]) isEqualTo ""}) exitWith {
    ["A staticDefense instruction has no id, so it was skipped."] call RW_fnc_warn;
};
_id = _id trim [" ", 0];

private _settings = [_instruction, _id] call RW_fnc_sdParseSettings;

[_id, _settings] call RW_fnc_sdCreate;
