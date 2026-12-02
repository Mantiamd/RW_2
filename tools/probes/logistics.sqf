/*
    Probe for tools\test-run.ps1 -Mode probe: does the RW_Test catalog Logistics Route L04_LR_Trail (Tien Giang) run
    through all its stages, and do its mules carry one random load of packItems and go back to data unseen?
    1. Checks every default packItems class exists, and on four test men runs RW_fnc_lrMules "setup" (which leaves
       them with no pack) and puts on each a pack from RW_fnc_lrPacks "new" with one item class, to log what it holds.
    2. Sets the date to night and starts the catalog instruction through the real handler with one load, a fast data
       boat and short stash and drop waits. Follows the load by its debug marker ("<id> loads") and logs each stage.
    3. When the load reaches its first carry stage, moves the player 150 m from it so the mules spawn and logs their
       packs. A stash guard is tagged as a mule too, so each line gives the man's group.
    4. Moves the player back to the hub and logs whether the mules go back to data, then follows the load through
       the remaining stages to the end of the route.
    The reveal is not tested here: a reveal loses the load at once (RW_fnc_lrLive), so the stages after it would
    never run. probe_logistics_ded1 (2026-11-26) covered it: packs dropped with their load, a pistol drawn, one
    group per mule.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server, single player or dedicated; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
// RWT_tp is the test player (fn_probeRun.sqf). On a dedicated server the runner makes them captive and unhurt
// from their own machine; these two only take effect where the unit is local, as in single player.
if (local RWT_tp) then { RWT_tp setCaptive true; RWT_tp allowDamage false };
private _id = "L04_LR_Trail";
format ["player side %1", side group RWT_tp] call _log;

// 1. Pack items and setup on test men.
private _defaults = ["vn_rpg2_mag", "vn_rpd_100_mag", "vn_rgd33_grenade_mag", "vn_type56_mag"];
{
    format ["packItem %1: CfgMagazines %2, CfgWeapons %3", _x, isClass (configFile >> "CfgMagazines" >> _x), isClass (configFile >> "CfgWeapons" >> _x)] call _log;
} forEach _defaults;
private _testPos = RWT_tp getPos [40, 0];
private _testGroup = createGroup [east, true];
{
    private _man = _testGroup createUnit ["vn_c_men_22", _testPos, [], 5, "NONE"];
    private _settings = createHashMapFromArray [["packClassnames", ["vn_o_pack_01", "vn_o_pack_02"]], ["packItems", [_x]], ["muleCount", 1]];
    ["setup", [_man], _settings] call RW_fnc_lrMules;
    ["wear", _man, (["new", _settings] call RW_fnc_lrPacks) select 0] call RW_fnc_lrPacks;
    format ["setup with %1: pack %2, %3 items %4, weapons %5", _x, backpack _man, count backpackItems _man, (backpackItems _man) arrayIntersect (backpackItems _man), weapons _man] call _log;
    deleteVehicle _man;
} forEach _defaults;
deleteGroup _testGroup;

// 2. Night and the route.
setDate [1968, 6, 15, 21, 30];
sleep 1;
private _entry = [_id] call RWT_fnc_entry;
private _instruction = [+(_entry get "instruction")] call RW_fnc_pairsToHashMap;
_instruction set ["loadInterval", 7200];
_instruction set ["boatSpeed", 80];
// Fast data walking, so the 7 km carry leg fits in the run. Live mules still walk.
_instruction set ["muleSpeed", 80];
_instruction set ["stashTime", 30];
_instruction set ["waitTime", 30];
_instruction set ["pistolChance", 30];
{
    private _stage = _x;
    { if ((_x select 0) == "waitTime") then { _x set [1, 30] } } forEach _stage;
} forEach (_instruction get "stages");
private _handler = (missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap]) get "logisticsRoute";
[_instruction] call _handler;
format ["started %1 at daytime %2", _id, dayTime] call _log;

private _hub = getPosATL RWT_tp;
private _fnc_load = {
    private _markers = (missionNamespace getVariable ["RW_debug_markers", createHashMap]) getOrDefault [format ["%1 loads", _id], []];
    if (_markers isEqualTo []) exitWith { [] };
    private _m = _markers select 0;
    [_m select 1, _m select 4, _m select 3]
};
private _fnc_mules = { allUnits select { alive _x && {(_x getVariable ["RW_lr_id", ""]) == _id} && {(_x getVariable ["RW_lr_role", ""]) == "mule"} } };

private _lastText = "";
private _carryDone = false;
private _seenLoad = false;
private _start = time;
while { time - _start < 50 * 60 } do {
    sleep 5;
    private _load = call _fnc_load;
    if (_load isEqualTo [] && {_seenLoad}) exitWith {};
    if (_load isEqualTo []) then { continue };
    _seenLoad = true;
    _load params ["_pos", "_text", "_color"];
    if (_text != _lastText) then {
        _lastText = _text;
        format ["%1 s: %2 at %3 (%4)", round (time - _start), _text, [_pos] call RW_fnc_posToGrid, _color] call _log;
    };

    // 3. The carry leg.
    if (!_carryDone && {"(carry)" in _text}) then {
        _carryDone = true;
        RWT_tp setPosATL ((_pos getPos [150, random 360]) vectorAdd [0, 0, 0]);
        format ["moved player 150 m from the load at %1", [_pos] call RW_fnc_posToGrid] call _log;
        private _t = time;
        waitUntil { sleep 2; (call _fnc_mules) isNotEqualTo [] || {time - _t > 60} };
        private _mules = call _fnc_mules;
        format ["%1 mules on the map after %2 s", count _mules, round (time - _t)] call _log;
        {
            private _items = backpackItems _x;
            format ["mule %1 (%2, group %7): pack %3, %4 items %5, weapons %6", _forEachIndex, typeOf _x, backpack _x, count _items, _items arrayIntersect _items, weapons _x, groupId group _x] call _log;
        } forEach _mules;

        if (_mules isNotEqualTo []) then {
            // 4. Back to data.
            RWT_tp setPosATL (_hub getPos [10, 0]);
            format ["player back at the hub, %1 m from the load", round (RWT_tp distance2D _pos)] call _log;
            sleep 20;
            format ["after 20 s at the hub: %1 route mules alive on the map, load marker %2", count (call _fnc_mules), (call _fnc_load) param [1, "none"]] call _log;
        };
    };
};
format ["finished after %1 s, load marker %2, result %3", round (time - _start), call _fnc_load,
    (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault [_id, []]] call _log;
