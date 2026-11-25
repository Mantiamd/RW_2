/*
    Probe for tools\test-run.ps1 -Mode probe: why both Waterway Ambience boats in the perf run (waterwayAmbience_1_1,
    grid 04630549, route 04260445 04750406 05110461) were "wrecked" within minutes. Spawns the same instruction with
    debug on and no enemies around, stands the player 480 m from the start (inside the 1500 m trigger), and for
    8 minutes logs each RW waterway boat every 5 s (damage, crew alive, speed, water depth under it), plus every damage
    event on a boat or its crew (source, selection, damage) and every death.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
RWP_log = _log;

private _ins = createHashMapFromArray [
    ["type", "waterwayAmbience"], ["id", "wreckProbe"], ["grid", "04630549"],
    ["waypointGrids", ["04260445", "04750406", "05110461"]], ["spawnMode", "trigger"], ["debug", true]
];
private _handler = RW_core_instructionHandlers get "waterwayAmbience";
if (isNil "_handler") exitWith { "no waterwayAmbience handler" call _log };

private _start = ["04630549"] call RW_fnc_gridToPos;
private _target = _start getPos [480, 0];
private _safe = [_target, 0, 150, 2, 0, 0.5, 0, [], [_target, _target]] call BIS_fnc_findSafePos;
player setPosATL [_safe select 0, _safe select 1, 0];
player allowDamage false;
format ["player at %1, %2 m from the start", [getPosATL player] call RW_fnc_posToGrid, round (player distance2D _start)] call _log;

[_ins] call _handler;

private _seen = [];
private _end = time + 480;
while { time < _end } do {
    sleep 5;
    private _boats = (vehicles select { _x isKindOf "Ship" && {_x distance2D _start < 3000} });
    {
        private _b = _x;
        if !(_b in _seen) then {
            _seen pushBack _b;
            format ["new boat %1 %2 at %3", typeOf _b, _b, [getPosATL _b] call RW_fnc_posToGrid] call _log;
            { _x addEventHandler ["HandleDamage", {
                params ["_unit", "_sel", "_dmg", "_src", "_proj"];
                if (_dmg > 0.05) then { format ["damage %1 (%2) sel '%3' dmg %4 source %5 (%6) projectile '%7'", typeOf _unit, _unit, _sel, _dmg toFixed 2, _src, typeOf _src, _proj] call RWP_log };
                nil
            }]; _x addEventHandler ["Killed", {
                params ["_unit", "_killer"];
                format ["killed %1 (%2) by %3 (%4) at %5, water %6", typeOf _unit, _unit, _killer, typeOf _killer, [getPosATL _unit] call RW_fnc_posToGrid, surfaceIsWater getPosATL _unit] call RWP_log;
            }] } forEach ([_b] + crew _b);
        };
        private _p = getPosASL _b;
        format ["t=%1 boat %2 dmg %3 crew %4/%5 speed %6 depth %7 water %8 grid %9", round time, _b, (damage _b) toFixed 2,
            { alive _x } count crew _b, count crew _b, round speed _b, ((_p select 2) - getTerrainHeightASL _p) toFixed 1, surfaceIsWater _p,
            [getPosATL _b] call RW_fnc_posToGrid] call _log;
    } forEach _boats;
};
format ["done: %1 boats seen", count _seen] call _log;
