/*
    Spawns a Wiretap objective: its line of poles from RW_fnc_wtLine, a tap carried over from an earlier cycle, and
    its defenders around the middle pole. A line retrieved in an earlier cycle stands untappable without defenders.
    Returns grpNull, because the objective spawns once. Server only; called by RW_fnc_spawnScheduler.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_line", [], [[]]]];

if (!isServer) exitWith { grpNull };

private _id = _objective get "id";
private _retrieved = (_objective get "status") == "retrieved";

private _poles = _objective get "poles";
{
    private _pole = [_objective, _x, _forEachIndex] call RW_fnc_wtPole;
    if (!isNull _pole) then {
        _poles pushBack _pole;
        (_objective get "poleGrids") pushBack ([getPosATL _pole] call RW_fnc_posToGrid);
    };
} forEach _line;

if (_poles isEqualTo []) exitWith {
    [format ["Wiretap '%1' found a road but every pole spot was on a bridge, in water or inside a Home Base area, so it was skipped.", _id]] call RW_fnc_warn;
    grpNull
};

private _groups = [];
if (!_retrieved) then {
    if (_settings get "tapped") then { [_poles select 0, objNull] call RW_fnc_wtPlace };

    _objective set ["status", "spawned"];
    _groups = [_objective, _settings, getPosATL (_poles select floor (count _poles / 2))] call RW_fnc_objectiveGarrison;
};

[_objective] call RW_fnc_wtReport;

if (_settings get "debug") then {
    private _unitCount = 0;
    { _unitCount = _unitCount + count units _x } forEach _groups;
    diag_log format ["RW Wiretap '%1': spawned %2 of %3 poles at grids %4, %5 defender groups with %6 units.",
        _id, count _poles, _settings get "poleCount", _objective get "poleGrids", count _groups, _unitCount];
};

grpNull
