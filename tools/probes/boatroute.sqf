/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated] on rtbf_tien_giang: why Boat Route boats are destroyed with
    nobody firing (perf run rwbm_20261126_180429_c1; fix check rwbm_20261126_221921_c1, boat 1_1 lost at 05440393).
    Uses that fix check's boatRoute_1_1 waypoints (44 points along the water, 3152 m).
    1. Resolves the route through RW_fnc_brParseSettings and walks every leg in 1 m steps: metres on land, metres
       shallower than 0.5 m and 1.0 m (depth = -getTerrainHeightASL), and the shallowest spot. Logs every leg that
       touches land or water under 0.5 m deep, and the turn angle at each point sharper than 60 degrees.
    2. Starts the route uncached (spawn mode timer, no delay, debug on) and follows its boat: every second logs
       position, grid, water, depth, speed, damage, route index and column state; logs every HandleDamage hit over
       0.01 with selection, source and projectile, and every EPE contact. Stops when the boat dies, the column
       finishes, or after 600 s. The player stays where he is, about as far as he was in the fix check.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _grid = { [_this] call RW_fnc_posToGrid };
player allowDamage false;
player setCaptive true;

private _waypoints = ["05830538", "05820533", "05820530", "05800527", "05780524", "05770515", "05790508", "05830496", "05850487",
    "05870478", "05890471", "05910464", "05910462", "05930459", "05960450", "05980441", "06010433", "06040426", "06050422",
    "06040420", "05930417", "05800412", "05780411", "05730410", "05690408", "05670406", "05630404", "05590400", "05570399",
    "05530397", "05510395", "05460389", "05440387", "05430389", "05430403", "05430417", "05430432", "05430446", "05430461",
    "05370461", "05320461", "05300461", "05220461", "05110461"];
private _instruction = createHashMapFromArray [
    ["type", "boatRoute"], ["id", "probe_br"], ["grid", "05870552"], ["waypointGrids", _waypoints], ["debug", true],
    ["cached", false], ["spawnMode", "timer"], ["spawnDelay", 0], ["repeat", false],
    ["boatClassnames", ["vn_o_boat_01_mg_01"]]
];
format ["world %1, player at %2", worldName, (getPosATL player) call _grid] call _log;

// 1. The route as RW resolves it, walked leg by leg.
private _anchor = ["05870552"] call RW_fnc_gridToPos;
private _settings = [_instruction, "probe_br", _anchor] call RW_fnc_brParseSettings;
if (isNil "_settings") exitWith { "brParseSettings returned nil" call _log };
private _route = _settings get "route";
format ["route %1 points, %2 m, boat speed %3 km/h, arrival %4 m, snap %5 m, stuckTime %6", count _route, round (_settings get "routeLength"),
    _settings get "boatSpeed", _settings get "arrivalRadius", _settings get "waterSnapRadius", _settings get "stuckTime"] call _log;
private _totLand = 0; private _totShallow = 0;
for "_i" from 1 to (count _route - 1) do {
    private _a = _route select (_i - 1);
    private _b = _route select _i;
    private _len = _a distance2D _b;
    private _land = 0; private _under05 = 0; private _under10 = 0; private _minDepth = 1e9; private _minAt = _a;
    for "_s" from 0 to (floor _len) do {
        private _p = _a vectorAdd ((_b vectorDiff _a) vectorMultiply (_s / (_len max 0.01)));
        _p set [2, 0];
        private _depth = -(getTerrainHeightASL _p);
        if (!surfaceIsWater _p) then { _land = _land + 1 };
        if (_depth < 0.5) then { _under05 = _under05 + 1 };
        if (_depth < 1.0) then { _under10 = _under10 + 1 };
        if (_depth < _minDepth) then { _minDepth = _depth; _minAt = _p };
    };
    _totLand = _totLand + _land; _totShallow = _totShallow + _under05;
    if (_land > 0 || {_under05 > 0}) then {
        format ["leg %1 (%2 -> %3) %4 m: land %5 m, under 0.5 m deep %6 m, under 1 m %7 m, shallowest %8 m at %9",
            _i, _a call _grid, _b call _grid, round _len, _land, _under05, _under10, _minDepth toFixed 2, _minAt call _grid] call _log;
    };
};
for "_i" from 1 to (count _route - 2) do {
    private _in = (_route select (_i - 1)) getDir (_route select _i);
    private _out = (_route select _i) getDir (_route select (_i + 1));
    private _turn = abs (((_out - _in) + 540) mod 360 - 180);
    if (_turn > 60) then {
        format ["turn at point %1 (%2): %3 deg, legs %4 m and %5 m, depth there %6 m", _i, (_route select _i) call _grid, round _turn,
            round ((_route select (_i - 1)) distance2D (_route select _i)), round ((_route select _i) distance2D (_route select (_i + 1))),
            (-(getTerrainHeightASL (_route select _i))) toFixed 2] call _log;
    };
};
format ["route total: %1 m on land, %2 m under 0.5 m deep", _totLand, _totShallow] call _log;

// 2. A real boat on it.
private _before = if (isNil "RW_boatRoute_columns") then { 0 } else { count RW_boatRoute_columns };
[_instruction] call RW_fnc_brInstruction;
private _t0 = time;
waitUntil { sleep 1; (!isNil "RW_boatRoute_columns" && {count RW_boatRoute_columns > _before}) || {time - _t0 > 60} };
if (isNil "RW_boatRoute_columns" || {count RW_boatRoute_columns <= _before}) exitWith { "no column spawned within 60 s" call _log };
private _column = RW_boatRoute_columns select (count RW_boatRoute_columns - 1);
private _rec = (_column get "boats") select 0;
private _boat = _rec get "boat";
format ["boat %1 at %2, crew %3, %4 m from the player", typeOf _boat, (getPosASL _boat) call _grid, count crew _boat, round (_boat distance2D player)] call _log;
RWP_br_hits = 0;
_boat addEventHandler ["HandleDamage", {
    params ["_unit", "_selection", "_damage", "_source", "_projectile", "_hitIndex", "_instigator"];
    private _was = if (_hitIndex < 0) then { damage _unit } else { _unit getHitIndex _hitIndex };
    if (_damage - _was > 0.01 && {RWP_br_hits < 60}) then {
        RWP_br_hits = RWP_br_hits + 1;
        diag_log text format ["RWT PROBE hit t=%1 %2 '%3' %4 -> %5, source %6, projectile '%7', at %8, speed %9, depth %10", round time, typeOf _unit,
            _selection, _was toFixed 2, _damage toFixed 2, _source, _projectile, [getPosASL _unit] call RW_fnc_posToGrid, round speed _unit,
            (-(getTerrainHeightASL getPosASL _unit)) toFixed 2];
    };
    nil
}];
_boat addEventHandler ["EpeContactStart", {
    params ["_object1", "_object2", "_selection1", "_selection2", "_force"];
    diag_log text format ["RWT PROBE contact t=%1 with %2 (%3), force %4, at %5, depth %6", round time, _object2, typeOf _object2, round _force,
        [getPosASL _object1] call RW_fnc_posToGrid, (-(getTerrainHeightASL getPosASL _object1)) toFixed 2];
}];
_boat addEventHandler ["Killed", { diag_log text format ["RWT PROBE boat KILLED t=%1 at %2", round time, [getPosASL (_this select 0)] call RW_fnc_posToGrid] }];
{ _x addEventHandler ["Killed", { diag_log text format ["RWT PROBE crew %1 KILLED t=%2, in vehicle %3", typeOf (_this select 0), round time, !isNull objectParent (_this select 0)] }] } forEach crew _boat;

private _t1 = time;
while { alive _boat && {time - _t1 < 600} && {(_column get "state") in ["CRUISE", "HALT", "FLEE"]} } do {
    private _p = getPosASL _boat;
    format ["t=%1 %2 water %3 depth %4 z %5 speed %6 dmg %7 index %8 next %9 (%10 m) dir %11 state %12", round (time - _t1), _p call _grid,
        surfaceIsWater _p, (-(getTerrainHeightASL _p)) toFixed 2, (_p select 2) toFixed 2, round speed _boat, (damage _boat) toFixed 2,
        _rec get "index", (_route select (_rec get "index")) call _grid, round (_p distance2D (_route select (_rec get "index"))),
        round getDir _boat, _column get "state"] call _log;
    sleep 1;
};
format ["end: alive %1, damage %2, state %3, index %4 of %5, at %6, after %7 s", alive _boat, (damage _boat) toFixed 2, _column get "state",
    _rec get "index", count _route - 1, (getPosASL _boat) call _grid, round (time - _t1)] call _log;
"done" call _log;
