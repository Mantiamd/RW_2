/*
    Probe for tools\test-run.ps1 -Mode probe: do Logistics Route supplies change hands in front of a player? Uses the
    RW_Test catalog route L04_LR_Trail (Tien Giang): boat from the edge, stash, carry, drop, carry, stash, boat.
    1. RW_fnc_lrPacks on its own: "new" packs from the defaults, "wear" / "read" / "take" on a test man, and
       "load" / "inventory" / "unload" on a test truck, so the inventory removal is checked by itself.
    2. Sets the date to night and starts the catalog instruction through the real handler with three loads 300 s
       apart, stashTime 20, a 30 s drop wait and debug on. The player stands 120 m from the first stash so the boats
       spawn as they come in. The route hashmap is read from the stash guard (RW_lr_route). Each load's boat leg is
       moved on to 1,200 m short of the stash while it is still data, and a load ahead on the 7,300 m carry is moved
       to its end once it is data, since a stage only takes a load when the next one is free; so the run stays short.
    3. Load 1, watched: logs the mules waiting at the stash before the boat lands (they must have no pack), every
       2 s of the handoff (each walker's distance to his partner and who holds a pack), the packs the mules hold
       when it ends, and the seconds from the end of the handoff to the mules leaving (stashTime is 20).
    4. Load 2, time limit: as soon as its handoff starts, sets its time limit to now and logs that it ends at once
       with the packs on the mules.
    5. Load 3, players leave: as soon as its handoff starts, moves the player 3 km away and logs that the load went
       back to data with its packs list intact and no handoff left running.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server, single player or dedicated; the mission ends when it
    returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
if (local RWT_tp) then { RWT_tp setCaptive true; RWT_tp allowDamage false };
private _id = "L04_LR_Trail";

// 1. The pack helper on its own.
private _settings = createHashMapFromArray [
    ["packClassnames", ["vn_o_pack_01", "vn_o_pack_02"]],
    ["packItems", ["vn_rpg2_mag", "vn_rgd33_grenade_mag"]],
    ["muleCount", 3]
];
private _packs = ["new", _settings] call RW_fnc_lrPacks;
format ["new packs: %1", _packs] call _log;
private _testPos = RWT_tp getPos [40, 0];
private _testGroup = createGroup [east, true];
private _man = _testGroup createUnit ["vn_c_men_22", _testPos, [], 5, "NONE"];
["setup", [_man], _settings] call RW_fnc_lrMules;
format ["after setup: backpack '%1'", backpack _man] call _log;
private _worn = ["wear", _man, _packs select 0] call RW_fnc_lrPacks;
format ["wear %1: got %2, read %3", _packs select 0, _worn, ["read", _man] call RW_fnc_lrPacks] call _log;
private _taken = ["take", _man] call RW_fnc_lrPacks;
format ["take: %1, backpack now '%2'", _taken, backpack _man] call _log;
deleteVehicle _man;
deleteGroup _testGroup;
private _truck = createVehicle ["vn_o_wheeled_z157_01", _testPos getPos [20, 90], [], 0, "NONE"];
clearItemCargoGlobal _truck;
clearMagazineCargoGlobal _truck;
clearWeaponCargoGlobal _truck;
["load", _truck, _packs] call RW_fnc_lrPacks;
format ["truck after load: magazines %1", getMagazineCargo _truck] call _log;
format ["truck inventory read: %1", ["inventory", _truck, _packs] call RW_fnc_lrPacks] call _log;
private _got = ["unload", _truck, _packs select 0] call RW_fnc_lrPacks;
format ["unload %1: got %2, magazines now %3", _packs select 0, _got, getMagazineCargo _truck] call _log;
deleteVehicle _truck;

// 2. Night and the route.
private _hub = getPosATL RWT_tp;
setDate [1968, 6, 15, 21, 30];
sleep 1;
private _entry = [_id] call RWT_fnc_entry;
private _instruction = [+(_entry get "instruction")] call RW_fnc_pairsToHashMap;
_instruction set ["loadInterval", 300];
_instruction set ["stashTime", 20];
_instruction set ["waitTime", 30];
_instruction set ["debug", true];
{
    private _stage = _x;
    { if ((_x select 0) == "waitTime") then { _x set [1, 30] } } forEach _stage;
} forEach (_instruction get "stages");
private _handler = (missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap]) get "logisticsRoute";
[_instruction] call _handler;
format ["started %1 at daytime %2", _id, dayTime] call _log;

// The first stash from the route's debug markers, once it has planned.
private _stash = [];
private _t = time;
waitUntil {
    sleep 2;
    private _markers = (missionNamespace getVariable ["RW_debug_markers", createHashMap]) getOrDefault [_id, []];
    private _at = _markers findIf { (_x select 0) == "icon" && {(_x select 4) == format ["%1 2 stash", _id]} };
    if (_at != -1) then { _stash = (_markers select _at) select 1 };
    _stash isNotEqualTo [] || {time - _t > 300}
};
if (_stash isEqualTo []) exitWith { "no stash marker after 300 s, stopping" call _log };
private _stand = _stash;
for "_try" from 1 to 24 do {
    private _p = _stash getPos [120, _try * 15];
    if (!surfaceIsWater _p) exitWith { _stand = _p };
};
RWT_tp setPosATL _stand;
format ["player 120 m from stash 1 at %1", [_stash] call RW_fnc_posToGrid] call _log;

private _route = createHashMap;
_t = time;
waitUntil {
    sleep 2;
    private _guard = allUnits select { (_x getVariable ["RW_lr_id", ""]) == _id };
    if (_guard isNotEqualTo []) then { _route = (_guard select 0) getVariable ["RW_lr_route", createHashMap] };
    count _route > 0 || {time - _t > 120}
};
if (count _route == 0) exitWith { "no route man near the stash after 120 s, stopping" call _log };
"route found through the stash guard" call _log;

private _fnc_load = {
    params ["_n"];
    private _loads = (_route get "loads") select { (_x get "n") == _n };
    [createHashMap, _loads select 0] select (_loads isNotEqualTo [])
};
private _fnc_who = { _this apply { format ["%1%2", [name _x, "dead"] select !alive _x, ["", "+pack"] select (backpack _x isNotEqualTo "")] } };

// 3, 4 and 5: one load each.
{
    private _n = _forEachIndex + 1;
    private _test = _x;
    format ["load %1 (%2): waiting for it to reach stash 1", _n, _test] call _log;
    private _waitLogged = false;
    private _start = time;
    private _pending = createHashMap;
    // Up to 40 minutes for the boat leg, then the handoff.
    while { time - _start < 2400 } do {
        sleep 1;
        private _load = [_n] call _fnc_load;
        if (count _load == 0) then { continue };
        // Off the map on the boat leg: straight on to 1,200 m short of the stash.
        if ((_load get "stage") == 0 && {!(_load get "live")}) then {
            private _length = ((_route get "stages") select 0) get "length";
            if ((_load get "progress") < _length - 1200) then {
                _load set ["progress", _length - 1200];
                format ["load %1: boat leg moved on to %2 of %3 m", _n, round (_length - 1200), round _length] call _log;
            };
        };
        // A load ahead walking the 7,300 m carry as data holds the stash behind it, so it is moved on to the carry's end.
        {
            if ((_x get "n") != _n && {(_x get "stage") == 2} && {!(_x get "live")}) then {
                private _carry = ((_route get "stages") select 2) get "length";
                if ((_x get "progress") < _carry - 50) then {
                    _x set ["progress", _carry - 50];
                    format ["load %1: load %2 moved on to the end of the carry, so the stash can empty", _n, _x get "n"] call _log;
                };
            };
        } forEach (_route get "loads");
        private _waiting = _load getOrDefault ["waiting", createHashMap];
        if (!_waitLogged && {count _waiting > 0}) then {
            _waitLogged = true;
            format ["load %1: receivers wait for stage %2 (%3): %4, load on stage %5 at %6 m", _n, _waiting get "stage", _waiting get "type",
                (_waiting get "units") call _fnc_who, _load get "stage", round (_load get "progress")] call _log;
        };
        _pending = _load getOrDefault ["pending", createHashMap];
        if (count _pending > 0) exitWith {};
    };
    if (count _pending == 0) then { format ["load %1: no handoff seen", _n] call _log; continue };
    private _load = [_n] call _fnc_load;
    format ["load %1: handoff started on stage %2 with %3 jobs, packs list %4", _n, _load get "stage", count (_pending get "jobs"), _load get "packs"] call _log;

    switch (_test) do {
        case "watch": {
            private _t0 = time;
            while { count (_load getOrDefault ["pending", createHashMap]) > 0 && {time - _t0 < 150} } do {
                {
                    private _walker = _x get "walker";
                    private _to = _x getOrDefault ["to", _x get "from"];
                    format ["load 1 +%1 s: job %2 %3 -> %4, %5 m%6", round (time - _t0), _forEachIndex,
                        [_walker] call _fnc_who, [[_to] call _fnc_who, str _to] select (_to isEqualType objNull && {!(_to isKindOf "CAManBase")}),
                        round (_walker distance2D _to), ["", " done"] select (_x getOrDefault ["done", false])] call _log;
                } forEach (_pending get "jobs");
                sleep 2;
            };
            private _tEnd = time;
            private _receivers = (_load getOrDefault ["waiting", createHashMap]) getOrDefault ["units", []];
            format ["load 1: handoff ended after %1 s; receivers %2; packs list %3", round (_tEnd - _t0), _receivers call _fnc_who, _load get "packs"] call _log;
            private _stage = _load get "stage";
            waitUntil { sleep 1; (_load get "stage") != _stage || {time - _tEnd > 120} };
            format ["load 1: left the stash for stage %1 after %2 s (stashTime 20); carriers %3", _load get "stage", round (time - _tEnd), (_load get "units") call _fnc_who] call _log;
            // The mules must walk on along the carry: their movement and orders, every 30 s for 2 minutes.
            private _from = (_load get "units") apply { getPosATL _x };
            for "_k" from 1 to 4 do {
                sleep 30;
                private _men = _load get "units";
                private _group = group (_men param [0, objNull]);
                format ["load 1 +%1 s on the carry: progress %2 m, live %3, moved %4 m, group waypoints %5 current %6, %7", _k * 30,
                    round (_load get "progress"), _load get "live",
                    _men apply { round (_x distance2D (_from param [_men find _x, getPosATL _x])) }, count waypoints _group, currentWaypoint _group,
                    _men apply { [currentCommand _x, unitReady _x, _x checkAIFeature "MOVE", round speed _x, behaviour _x] }] call _log;
            };
        };
        case "timeout": {
            _pending set ["until", time - 1];
            sleep 4;
            private _receivers = (_load getOrDefault ["waiting", createHashMap]) getOrDefault ["units", []];
            format ["load 2: after the forced time limit, handoff running %1; receivers %2; packs list %3",
                count (_load getOrDefault ["pending", createHashMap]) > 0, _receivers call _fnc_who, _load get "packs"] call _log;
        };
        case "leave": {
            private _packsBefore = +(_load get "packs");
            // Dry ground well out of presence range: the start point if it is far enough, else a search.
            private _away = _hub;
            if ((_away distance2D _stash) < 1300) then {
                for "_try" from 0 to 23 do {
                    private _p = _stash getPos [3000, _try * 15];
                    if (!surfaceIsWater _p) exitWith { _away = _p };
                };
            };
            RWT_tp setPosATL _away;
            format ["load 3: player moved %2 m away mid-handoff, packs list before %1", _packsBefore, round (_away distance2D _stash)] call _log;
            sleep 8;
            format ["load 3: live %1, handoff running %2, receivers left %3, packs list %4", _load get "live",
                count (_load getOrDefault ["pending", createHashMap]) > 0, count (_load getOrDefault ["waiting", createHashMap]), _load get "packs"] call _log;
        };
    };
} forEach ["watch", "timeout", "leave"];

format ["finished, result %1", (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault [_id, []]] call _log;
