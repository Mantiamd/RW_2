/*
    Probe for tools\test-run.ps1 -Mode probe: why Mobile Mortar finds "no path" from grid 05000162 on Tien Giang
    (SEAL import, every cycle), while it walks fine from other grids. For the problem grid and a control grid that
    worked (05170189), it tries the same walk check the mortar uses (calculatePath "man" CARELESS, end within 50 m)
    to 36 ground points 200-800 m out, and logs per point:
    - water at the point, slope;
    - every PathCalculated event (the event can fire more than once): path length in points, end distance to the
      target, and the time it took;
    - whether the straight line to the point crosses water.
    First, a tide check: sites from the 0.9.5 flat-area index that RW_2 later called "placed on water". At each, the
    terrain height and surfaceIsWater at 06:00 on 1966-02-04 (the perf run's date) and 3, 6 and 9 hours later, with
    the sea surface height at a sea point, to see whether the water line moves with the hour.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };

// ---- tide check
private _tidePoints = [
    ["perf mortar", "03180312"], ["perf destroy", "04410323"], ["perf areaPatrol_1_3", "08150320"],
    ["SEAL c4 pond", "04270360"], ["verify_pond", "04060354"], ["river-fork mortar", "05000162"]
];
// A point well out at sea, to read the sea surface height (AGL 0 over water is the water surface).
private _sea = [];
{ if (surfaceIsWater _x && {getTerrainHeightASL _x < -5}) exitWith { _sea = _x } } forEach [[200, 200, 0], [500, 500, 0], [100, 5000, 0], [5000, 100, 0], [10000, 200, 0], [200, 10000, 0]];
setDate [1966, 2, 4, 6, 0];
sleep 2;
for "_h" from 0 to 9 step 3 do {
    if (_h > 0) then { skipTime 3; sleep 2 };
    private _seaZ = if (_sea isEqualTo []) then { "no sea point" } else { ((AGLToASL _sea) select 2) toFixed 2 };
    format ["tide %1 (+%2 h): sea surface ASL %3", date, _h, _seaZ] call _log;
    {
        _x params ["_label", "_grid"];
        private _p = [_grid] call RW_fnc_gridToPos;
        if (_p isEqualTo []) then { format ["tide %1 grid %2 invalid", _label, _grid] call _log; continue };
        private _wet = 0;
        for "_dx" from -10 to 10 step 5 do { for "_dy" from -10 to 10 step 5 do {
            if (surfaceIsWater [(_p select 0) + _dx, (_p select 1) + _dy, 0]) then { _wet = _wet + 1 };
        } };
        format ["tide +%1 h %2 %3: terrain ASL %4, water at centre %5, wet %6 of 25 points within 10 m", _h, _label, _grid,
            (getTerrainHeightASL _p) toFixed 2, surfaceIsWater _p, _wet] call _log;
    } forEach _tidePoints;
};
setDate [1966, 2, 4, 6, 0];
sleep 2;

private _fnc_paths = {
    params ["_from", "_to"];
    private _holder = [objNull, [], diag_tickTime];
    isNil {
        private _agent = calculatePath ["man", "CARELESS", ATLToASL [_from select 0, _from select 1, 0], ATLToASL [_to select 0, _to select 1, 0]];
        _holder set [0, _agent];
        if (isNull _agent) exitWith {};
        _agent setVariable ["RWP_events", []];
        _agent setVariable ["RWP_t0", diag_tickTime];
        _agent addEventHandler ["PathCalculated", {
            params ["_agent", "_path"];
            (_agent getVariable "RWP_events") pushBack [+_path, diag_tickTime - (_agent getVariable "RWP_t0")];
        }];
    };
    private _agent = _holder select 0;
    if (isNull _agent) exitWith { "agent null" };
    sleep 12;
    private _events = _agent getVariable ["RWP_events", []];
    deleteVehicle _agent;
    if (_events isEqualTo []) exitWith { "no event in 12 s" };
    (_events apply {
        _x params ["_path", "_t"];
        if (_path isEqualTo []) then { format ["empty after %1 s", _t toFixed 1] } else {
            format ["%1 pts end %2 m from target after %3 s", count _path, round ((_path select (count _path - 1)) distance2D _to), _t toFixed 1]
        }
    }) joinString " ; "
};

private _fnc_lineWater = {
    params ["_a", "_b"];
    private _d = _a distance2D _b;
    private _wet = 0;
    for "_s" from 10 to _d step 10 do {
        if (surfaceIsWater (_a getPos [_s, _a getDir _b])) then { _wet = _wet + 10 };
    };
    _wet
};

{
    _x params ["_label", "_grid"];
    private _anchor = [_grid] call RW_fnc_gridToPos;
    if (_anchor isEqualTo []) then { format ["%1 grid %2 invalid", _label, _grid] call _log; continue };
    _anchor = [_anchor select 0, _anchor select 1, 0];
    // Where a unit actually stands at the anchor (the crew spawns there).
    private _grp = createGroup [east, true];
    private _u = _grp createUnit ["vn_o_men_nva_33", _anchor, [], 0, "NONE"];
    sleep 2;
    private _stand = getPosATL _u;
    format ["%1 grid %2 anchor %3 water %4 unit stands at %5 (%6 m off) water %7 swimming %8", _label, _grid, [round (_anchor select 0), round (_anchor select 1)],
        surfaceIsWater _anchor, [round (_stand select 0), round (_stand select 1)], round (_stand distance2D _anchor), surfaceIsWater _stand,
        (animationState _u) find "swim" != -1 || {(animationState _u) find "ssw" != -1}] call _log;
    deleteVehicle _u;

    private _ok = 0;
    private _tried = 0;
    {
        private _dist = _x;
        for "_b" from 0 to 330 step 30 do {
            private _p = _anchor getPos [_dist, _b];
            _p set [2, 0];
            if (surfaceIsWater _p) then {
                format ["%1 %2 m bearing %3: water", _label, _dist, _b] call _log;
                continue;
            };
            _tried = _tried + 1;
            private _res = [_stand, _p] call _fnc_paths;
            if (_res regexMatch ".* end [0-4]?[0-9] m from target.*") then { _ok = _ok + 1 };
            format ["%1 %2 m bearing %3 (%4) slope %5 line water %6 m: %7", _label, _dist, _b, [_p] call RW_fnc_posToGrid,
                ((surfaceNormal _p) select 2) toFixed 2, [_stand, _p] call _fnc_lineWater, _res] call _log;
        };
    } forEach [200, 450, 700];
    format ["%1 summary: %2 of %3 dry points reachable within 50 m", _label, _ok, _tried] call _log;
} forEach [["problem", "05000162"], ["control", "05170189"]];
