/*
    Probe for tools\test-run.ps1 -Mode probe -World rtbf_oscar_eight: why Foot Patrol footPatrol_3_1 (grid 16571480,
    SOG cycle 3) never spawned although the player stood next to its grid. RW_fnc_spawnScheduler's trigger is created
    at the grid with triggerHeight 20, and Oscar Eight is hilly. For the anchor, this logs the terrain height there and
    at points 30-450 m out, then puts the player at each point and logs whether a scheduler-style trigger (radius 500,
    height 20, WEST PRESENT) and a height-free one activate, plus the player's ATL and ASL heights.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };

private _fnc_trigger = {
    params ["_pos", "_height"];
    private _t = createTrigger ["EmptyDetector", _pos, false];
    _t setTriggerArea [500, 500, 0, false, _height];
    _t setTriggerActivation ["WEST", "PRESENT", true];
    _t setTriggerStatements ["this", "", ""];
    _t
};

{
    _x params ["_label", "_grid"];
    private _anchor = [_grid] call RW_fnc_gridToPos;
    if (_anchor isEqualTo []) then { format ["%1 grid %2 invalid", _label, _grid] call _log; continue };
    _anchor = [_anchor select 0, _anchor select 1, 0];
    private _h20 = [_anchor, 20] call _fnc_trigger;
    private _hInf = [_anchor, -1] call _fnc_trigger;
    format ["%1 grid %2 terrain ASL %3, trigger getPos %4 getPosASL %5 area %6", _label, _grid, (getTerrainHeightASL _anchor) toFixed 1,
        (getPos _h20) apply { round _x }, (getPosASL _h20) apply { round _x }, triggerArea _h20] call _log;

    private _hits = 0;
    private _tried = 0;
    {
        private _dist = _x;
        for "_b" from 0 to 315 step 45 do {
            private _p = _anchor getPos [_dist, _b];
            if (surfaceIsWater _p) then { continue };
            player setPosATL [_p select 0, _p select 1, 0];
            sleep 1.5;
            _tried = _tried + 1;
            private _a20 = triggerActivated _h20;
            if (_a20) then { _hits = _hits + 1 };
            format ["%1 %2 m bearing %3: terrain ASL %4 (delta %5), player ATL %6 ASL %7, h20 %8, hInf %9", _label, _dist, _b,
                (getTerrainHeightASL _p) toFixed 1, ((getTerrainHeightASL _p) - (getTerrainHeightASL _anchor)) toFixed 1,
                ((getPosATL player) select 2) toFixed 1, ((getPosASL player) select 2) toFixed 1, _a20, triggerActivated _hInf] call _log;
        };
    } forEach [30, 100, 250, 450];
    format ["%1 summary: height-20 trigger active at %2 of %3 points within 450 m", _label, _hits, _tried] call _log;
    deleteVehicle _h20;
    deleteVehicle _hInf;
} forEach [["footPatrol_3_1", "16571480"], ["generic_3_1", "16581470"], ["reinforcements_3_2", "17141438"]];
