/*
    Probe for tools\test-run.ps1 -Mode probe: does the RW_Test catalog lane L03_WA_Sampans (Tien Giang) still cross
    land after waypoints were added along its two bad bends (00200366, 00190358 and the return leg 00260288,
    00300281, 00370271)? Starts the catalog entry's instruction through the real handler with spawn mode timer, so a
    boat launches with the player away at the hub, then every 20 s for 17 minutes (one loop is about 3.6 km, 15 minutes at 15 km/h) logs each lane boat's grid, speed
    and the waypoint it is nearest. The handler's land-crossing warnings and the lane's own debug lines ("a boat ..."
    when one is stuck or removed) are in the RPT.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
player setCaptive true;
player allowDamage false;

private _entry = ["L03_WA_Sampans"] call RWT_fnc_entry;
private _instruction = [+(_entry get "instruction")] call RW_fnc_pairsToHashMap;
_instruction set ["spawnMode", "timer"];
_instruction set ["maxActive", 1];
private _grids = [_instruction get "grid"] + (_instruction get "waypointGrids");
format ["route %1 (%2 points)", _grids, count _grids] call _log;
private _points = _grids apply { [_x] call RW_fnc_gridToPos };

private _handler = (missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap]) get "waterwayAmbience";
[_instruction] call _handler;
"started L03_WA_Sampans" call _log;

private _furthest = -1;
for "_t" from 1 to 51 do {
    sleep 20;
    private _boats = vehicles select { alive _x && {!isNil { _x getVariable "RW_waterway_lane" }} };
    private _lines = _boats apply {
        private _pos = getPosATL _x;
        private _near = -1;
        private _best = 1e9;
        { private _d = _pos distance2D _x; if (_d < _best) then { _best = _d; _near = _forEachIndex } } forEach _points;
        _furthest = _furthest max _near;
        format ["%1 at %2 speed %3 km/h, nearest point %4 (%5, %6 m)", typeOf _x, [_pos] call RW_fnc_posToGrid, round speed _x, _near, _grids select _near, round _best]
    };
    format ["%1 s: %2 boat(s) %3", _t * 20, count _boats, _lines joinString " | "] call _log;
};
format ["furthest point reached: %1 of %2", _furthest, count _grids - 1] call _log;
