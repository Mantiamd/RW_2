/*
    Sets up one Logistics Route: claims its ID, records its initial export result, then plans the stages, places
    each stash composition hidden, and runs the route loop (RW_fnc_lrTick) in the same scheduled thread for the
    rest of the session. _pos is only the anchor the ID and grid come from. Server only.

    A route whose stages cannot be placed on this map reports "inactive" and does nothing.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Logistics Route"] call RW_fnc_claimId) exitWith {};

private _route = createHashMapFromArray [
    ["id", _id],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["status", "active"],
    ["settings", _settings],
    ["stages", []],
    ["loads", []],
    ["leftovers", []],
    ["units", []],
    ["loadsSent", 0],
    ["deliveries", 0],
    ["exited", 0],
    ["loadsLost", 0],
    ["lossesByStage", []],
    ["losses", []],
    ["kia", 0],
    ["captured", 0],
    ["enemyKilled", 0],
    ["detected", false],
    ["contacts", []],
    ["questioned", 0],
    ["refused", 0],
    ["confirmed", 0]
];
[_route] call RW_fnc_lrReport;

// Road and trail searches can take several seconds, so planning and the loop run scheduled.
[_route, _settings] spawn {
    params ["_route", "_settings"];
    private _id = _route get "id";

    private _stages = [_id, _settings] call RW_fnc_lrPlan;
    if (isNil "_stages") exitWith {
        _route set ["status", "inactive"];
        [_route] call RW_fnc_lrReport;
    };
    _route set ["stages", _stages];
    _route set ["lossesByStage", _stages apply { 0 }];

    // A stash is its composition. It exists all night, hidden until a load arrives, and is never walked on by
    // simulation so a beached boat in it cannot be driven off.
    {
        if ((_x get "type") == "stash") then {
            private _objects = [_x get "composition", _x get "pos", _x get "dir"] call RW_fnc_spawnComposition;
            {
                _x enableSimulationGlobal false;
                _x hideObjectGlobal true;
            } forEach _objects;
            _x set ["objects", _objects];
            _x set ["shown", false];
            if (_objects isEqualTo []) then {
                [format ["Logistics Route '%1' stash stage %2 has no composition, so nothing marks it.", _id, _x get "number"]] call RW_fnc_warn;
            };
        };
    } forEach _stages;

    [_route] call RW_fnc_lrReport;

    if (_settings get "debug") then {
        private _markers = [];
        {
            private _number = _x get "number";
            if ((_x get "kind") == "leg") then {
                private _path = _x get "path";
                private _color = switch (_x get "type") do { case "boat": { "ColorBlue" }; case "truck": { "ColorOrange" }; default { "ColorGreen" } };
                _markers pushBack ["line", _path, _color];
                _markers pushBack ["icon", _path select 0, "mil_dot", _color, format ["%1 %2 %3", _id, _number, _x get "type"]];
            } else {
                _markers pushBack ["icon", _x get "pos", ["mil_flag", "mil_box"] select ((_x get "type") == "stash"), "ColorRed", format ["%1 %2 %3", _id, _number, _x get "type"]];
            };
        } forEach _stages;
        private _lastPath = (_stages select (count _stages - 1)) get "path";
        _markers pushBack ["icon", ((_stages select 0) get "path") select 0, "mil_start", "ColorBlack", format ["%1 START", _id]];
        _markers pushBack ["icon", _lastPath select (count _lastPath - 1), "mil_end", "ColorBlack", format ["%1 END", _id]];
        [_id, _markers] call RW_fnc_dbDraw;
        diag_log format ["RW Logistics Route '%1': %2 stages, %3.", _id, count _stages,
            (_stages apply { if ((_x get "kind") == "leg") then { format ["%1 %2 m", _x get "type", round (_x get "length")] } else { format ["%1 at %2", _x get "type", _x get "grid"] } }) joinString ", "];
    };

    [_route] call RW_fnc_lrTick;
};
