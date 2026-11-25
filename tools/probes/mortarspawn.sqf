/*
    Probe for tools\test-run.ps1 -Mode probe: why a Mobile Mortar crew spawned at 05000162 or 04960166 (Tien Giang,
    SEAL import) never walks anywhere, while the catalog crew at 09000700 does (the control).
    For each grid:
    - lists the terrain objects within 30 m of the spawn point, by type and model, and any other objects within 10 m;
    - spawns 8 soldiers (the crew's class) within 2 m of the point, each in its own group, orders each 60 m outward
      on its own bearing (0, 45, ... 315; a point on water gets the bearing skipped), waits 25 s and logs how far each
      got and whether calculatePath finds a route to his goal;
    - repeats after hiding the classes Mobile Mortar clears at a firing spot within 15 m, then within 40 m, then
      every terrain object within 40 m, to see which clearing frees them.
    The player stays at the hub, captive (AI far from the player still walk; probe_mmwatch1 showed it). An
    earlier version moved the player 150 m from each grid, which at 05000162 is the river: he drowned.
    Result (probe_mmspawn1): control 7 of 8 walked out; 05000162, ringed by bamboo, 0 of 7, 1 after a 15 m clear,
    5 after a 40 m clear. calculatePath agents were all gone when read 25 s later.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _class = "vn_o_men_nva_33";
private _clearClasses = ["TREE", "SMALL TREE", "BUSH", "ROCK", "ROCKS", "HIDE", "FENCE", "WALL"];

private _fnc_path = {
    params ["_from", "_to"];
    private _holder = [objNull];
    isNil {
        private _agent = calculatePath ["man", "CARELESS", ATLToASL [_from select 0, _from select 1, 0], ATLToASL [_to select 0, _to select 1, 0]];
        _holder set [0, _agent];
        if (isNull _agent) exitWith {};
        _agent setVariable ["RWP_events", []];
        _agent addEventHandler ["PathCalculated", { params ["_agent", "_path"]; (_agent getVariable "RWP_events") pushBack +_path }];
    };
    _holder
};

private _fnc_pathResult = {
    params ["_holder", "_to"];
    private _agent = _holder select 0;
    if (isNull _agent) exitWith { "agent null" };
    private _events = _agent getVariable ["RWP_events", []];
    deleteVehicle _agent;
    if (_events isEqualTo []) exitWith { "no path event" };
    private _last = _events select (count _events - 1);
    if (_last isEqualTo []) exitWith { "empty path" };
    format ["path ends %1 m from goal", round ((_last select (count _last - 1)) distance2D _to)]
};

// One pass: 8 soldiers walk 60 m outward. Returns how many got 20 m or more.
private _fnc_pass = {
    params ["_label", "_anchor"];
    private _men = [];
    private _goals = [];
    private _paths = [];
    for "_b" from 0 to 315 step 45 do {
        private _goal = _anchor getPos [60, _b];
        _goal set [2, 0];
        if (surfaceIsWater _goal) then { continue };
        private _grp = createGroup [east, true];
        private _u = _grp createUnit [_class, _anchor getPos [2, _b], [], 0, "CAN_COLLIDE"];
        _u setCaptive true;
        _u allowDamage false;
        _grp setBehaviour "AWARE";
        _grp setSpeedMode "NORMAL";
        _men pushBack [_u, _b, _goal];
        _paths pushBack [[getPosATL _u, _goal] call _fnc_path, _goal];
    };
    sleep 1;
    { (_x select 0) doMove (_x select 2) } forEach _men;
    sleep 25;
    private _moved = 0;
    {
        _x params ["_u", "_b", "_goal"];
        private _start = _anchor getPos [2, _b];
        private _d = (getPosATL _u) distance2D _start;
        if (_d >= 20) then { _moved = _moved + 1 };
        format ["%1 bearing %2: walked %3 m, %4 m from goal, %5", _label, _b, round _d, round ((getPosATL _u) distance2D _goal),
            (_paths select _forEachIndex) call _fnc_pathResult] call _log;
    } forEach _men;
    { private _g = group (_x select 0); deleteVehicle (_x select 0); deleteGroup _g } forEach _men;
    format ["%1 summary: %2 of %3 soldiers walked 20 m or more", _label, _moved, count _men] call _log;
    _moved
};

private _hidden = [];
{
    _x params ["_name", "_grid"];
    private _anchor = [_grid] call RW_fnc_gridToPos;
    _anchor = [_anchor select 0, _anchor select 1, 0];
    player setCaptive true;
    player allowDamage false;
    sleep 3;
    format ["%1 %2: terrain ASL %3, slope %4, water %5", _name, _grid, (getTerrainHeightASL _anchor) toFixed 2, ((surfaceNormal _anchor) select 2) toFixed 2, surfaceIsWater _anchor] call _log;

    // What is there.
    private _terrain = nearestTerrainObjects [_anchor, [], 30, false];
    private _byType = createHashMap;
    {
        private _key = (getModelInfo _x) select 0;
        _byType set [_key, (_byType getOrDefault [_key, 0]) + 1];
    } forEach _terrain;
    format ["%1 terrain objects within 30 m: %2", _name, count _terrain] call _log;
    { format ["%1   model %2 x%3", _name, _x, _byType get _x] call _log } forEach (keys _byType);
    {
        private _cls = nearestTerrainObjects [_anchor, [_x], 30, false];
        if (_cls isNotEqualTo []) then { format ["%1   type %2: %3 within 30 m, nearest %4 m", _name, _x, count _cls, round ((_cls select 0) distance2D _anchor)] call _log };
    } forEach ["TREE", "SMALL TREE", "BUSH", "ROCK", "ROCKS", "HIDE", "FENCE", "WALL", "BUILDING", "HOUSE", "FOREST", "FOREST BORDER", "FOREST TRIANGLE", "FOREST SQUARE", "BUNKER", "FOUNTAIN", "RUIN", "POWER LINES", "RAILWAY", "ROAD", "MAIN ROAD", "TRACK", "TRAIL", "BUSSTOP", "QUAY", "SHIPWRECK", "TRANSMITTER", "CROSS", "STACK", "TOURISM", "WATERTOWER", "LIGHTHOUSE", "FUELSTATION", "HOSPITAL", "CHAPEL", "CHURCH", "VIEW-TOWER"];
    private _other = (nearestObjects [_anchor, [], 10]) select { !(_x in _terrain) && {_x != player} };
    format ["%1 other objects within 10 m: %2", _name, _other apply { typeOf _x }] call _log;

    private _a = [format ["%1 as is", _name], _anchor] call _fnc_pass;

    private _h1 = nearestTerrainObjects [_anchor, _clearClasses, 15, false];
    { _x hideObjectGlobal true } forEach _h1;
    _hidden append _h1;
    private _b = [format ["%1 mortar classes cleared 15 m (%2 hidden)", _name, count _h1], _anchor] call _fnc_pass;

    private _h2 = nearestTerrainObjects [_anchor, _clearClasses, 40, false];
    { _x hideObjectGlobal true } forEach _h2;
    _hidden append _h2;
    private _c = [format ["%1 mortar classes cleared 40 m (%2 hidden)", _name, count _h2], _anchor] call _fnc_pass;

    private _h3 = nearestTerrainObjects [_anchor, [], 40, false];
    { _x hideObjectGlobal true } forEach _h3;
    _hidden append _h3;
    private _d = [format ["%1 every terrain object cleared 40 m (%2 hidden)", _name, count _h3], _anchor] call _fnc_pass;

    format ["%1 RESULT: walked 20 m+ as is %2, after 15 m clear %3, after 40 m clear %4, after full 40 m clear %5", _name, _a, _b, _c, _d] call _log;
    { _x hideObjectGlobal false } forEach _hidden;
    _hidden = [];
} forEach [["control", "09000700"], ["problem1", "05000162"], ["problem2", "04960166"]];
