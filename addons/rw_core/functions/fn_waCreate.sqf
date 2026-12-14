/*
    Sets up one Waterway Ambience lane: records its initial export result, optionally clears its banks, plans
    the herds and flocks along the route, then starts its spawn cycle. _pos is the trigger centre. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Waterway lane"] call RW_fnc_claimId) exitWith {};

// Boats are steered along the route, so one that passes through a Home Base exclusion area cannot be kept out.
private _check = +(_settings get "route");
if ((_settings get "routeMode") == "loop" && {count _check > 1}) then { _check pushBack (_check select 0) };
if !([_check] call RW_fnc_hbPathOutside) exitWith {
    [format ["Waterway lane '%1' passes through a Home Base area, so it was skipped.", _id]] call RW_fnc_warn;
};

private _lane = createHashMapFromArray [
    ["id", _id],
    ["spawnCount", 0],
    ["reachedEnd", 0],
    ["stuck", 0],
    ["boatsDestroyed", 0],
    ["civiliansKilled", 0],
    ["killsBySide", createHashMap]
];
[_lane] call RW_fnc_waReport;

private _route = _settings get "route";

if (_settings get "clearBanks") then {
    // hideObjectGlobal reaches every client and joining players, and the hidden trees no longer snag boats.
    private _cleared = 0;
    private _radius = _settings get "clearRadius";
    {
        {
            _x hideObjectGlobal true;
            _x enableSimulationGlobal false;
            _cleared = _cleared + 1;
        } forEach (nearestTerrainObjects [_x, ["TREE", "SMALL TREE", "BUSH"], _radius, false]);
    } forEach _route;
    if (_settings get "debug") then {
        diag_log format ["RW Waterway '%1': cleared %2 trees and bushes along the route.", _id, _cleared];
    };
};

// A loop sails back to the start, so that leg gets animals too. One way does not travel it.
private _line = +_route;
if ((_settings get "routeMode") == "loop" && {count _line > 1}) then { _line pushBack (_line select 0) };

private _planned = [];
if ((_settings get "waterBuffalo") || {_settings get "seagulls"}) then {
    // Shared by every lane, so two routes through one square do not each place a herd and a flock.
    if (isNil "RW_waterway_squares") then { RW_waterway_squares = createHashMap };
    _planned = [_line, _settings, { surfaceIsWater _this }, RW_waterway_squares] call RW_fnc_waPlan;
};

if (isNil "RW_waterway_sites") then { RW_waterway_sites = [] };
{
    _x set ["id", _id];
    _x set ["radius", _settings get "animalRadius"];
    _x set ["leave", _settings get "animalLeave"];
    _x set ["buffaloClass", _settings get "buffaloClassname"];
    _x set ["seagullClass", _settings get "seagullClassname"];
    _x set ["seagullCount", _settings get "seagullCount"];
    _x set ["debug", _settings get "debug"];
    _x set ["spawned", false];
    _x set ["units", []];
    RW_waterway_sites pushBack _x;
} forEach _planned;

if (_planned isNotEqualTo [] && {isNil "RW_waterway_animalHandler"}) then {
    RW_waterway_animalHandler = [{ [] call RW_fnc_waAnimals }, 5] call CBA_fnc_addPerFrameHandler;
};

if (_settings get "debug") then {
    diag_log format ["RW Waterway '%1': %2 route points from grid %3, mode %4, %5 stops, spawn mode %6, %7 animal site(s).",
        _id, count _route, [_route select 0] call RW_fnc_posToGrid, _settings get "routeMode",
        count (_settings get "haltIndices"), _settings get "spawnMode", count _planned];
    private _drawn = if ((_settings get "routeMode") == "loop") then { _route + [_route select 0] } else { _route };
    private _markers = [
        ["line", _drawn, "ColorCIV"],
        ["icon", _route select 0, "mil_start", "ColorCIV", format ["Waterway %1", _id]]
    ];
    {
        if ((_x get "buffalo") isNotEqualTo []) then {
            _markers pushBack ["icon", (_x get "buffalo") select 0, "mil_dot", "ColorGreen", "Buffalo"];
        };
        if ((_x getOrDefault ["seagull", []]) isNotEqualTo []) then {
            _markers pushBack ["icon", (_x get "seagull") select 0, "mil_dot", "ColorCIV", "Seagulls"];
        };
    } forEach _planned;
    [_id, _markers] call RW_fnc_dbDraw;
};

// The spawn scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_waSpawn, [_lane, _settings]] spawn RW_fnc_spawnScheduler;
