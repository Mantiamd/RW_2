/*
    Probe for tools\test-run.ps1 -Mode probe: a map's size, how its grid is numbered, and the places its config names.
    Logs "RWT PROBE ..." lines: worldSize, mapGridPosition at the corners and the centre, and every CfgWorlds Names
    entry as [name, type, position]. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _ws = worldSize;
format ["world %1 worldSize %2", worldName, _ws] call _log;
{
    _x params ["_label", "_pos"];
    format ["grid %1 %2 = %3", _label, _pos, mapGridPosition _pos] call _log;
} forEach [
    ["origin", [0, 0]],
    ["corner", [_ws, _ws]],
    ["nearCorner", [_ws - 1, _ws - 1]],
    ["centre", [_ws / 2, _ws / 2]],
    ["top-left", [0, _ws - 1]],
    ["bottom-right", [_ws - 1, 0]]
];
private _gridCfg = configFile >> "CfgWorlds" >> worldName >> "Grid";
format ["gridConfig offsetX %1 offsetY %2", getNumber (_gridCfg >> "offsetX"), getNumber (_gridCfg >> "offsetY")] call _log;

private _names = "true" configClasses (configFile >> "CfgWorlds" >> worldName >> "Names");
format ["names %1 entries", count _names] call _log;
{
    format ["name %1", str [getText (_x >> "name"), getText (_x >> "type"), getArray (_x >> "position")]] call _log;
} forEach _names;
