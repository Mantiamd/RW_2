/*
    Probe for tools\test-run.ps1 -Mode probe: does the RW_Test catalog Logistics Route L04_LR_Trail (Tien Giang) run
    through its stages, and do its mules carry one random load of packItems and leave it in a dropped pack?
    1. Checks every default packItems class exists, and runs RW_fnc_lrMules "setup" on four test men to log what
       each pack holds.
    2. Sets the date to night and starts the catalog instruction through the real handler with one load, a fast data
       boat and short stash and drop waits. Follows the load by its debug marker ("<id> loads") and logs each stage.
    3. When the load reaches a carry stage, moves the player 150 m from it so the mules spawn, logs their packs,
       then walks the player into them so they reveal, and logs each mule's choice and each dropped pack's contents.
    4. Moves the player 3 km away and logs whether the mules go back to data, then follows the load to the end.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
player setCaptive true;
player allowDamage false;
private _id = "L04_LR_Trail";
format ["player side %1", side group player] call _log;

// 1. Pack items and setup on test men.
private _defaults = ["vn_rpg2_mag", "vn_rpd_100_mag", "vn_rgd33_grenade_mag", "vn_type56_mag"];
{
    format ["packItem %1: CfgMagazines %2, CfgWeapons %3", _x, isClass (configFile >> "CfgMagazines" >> _x), isClass (configFile >> "CfgWeapons" >> _x)] call _log;
} forEach _defaults;
private _testPos = player getPos [40, 0];
private _testGroup = createGroup [east, true];
{
    private _man = _testGroup createUnit ["vn_c_men_22", _testPos, [], 5, "NONE"];
    private _settings = createHashMapFromArray [["packClassnames", ["vn_o_pack_01", "vn_o_pack_02"]], ["packItems", [_x]]];
    ["setup", [_man], _settings] call RW_fnc_lrMules;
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

private _hub = getPosATL player;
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
        player setPosATL ((_pos getPos [150, random 360]) vectorAdd [0, 0, 0]);
        format ["moved player 150 m from the load at %1", [_pos] call RW_fnc_posToGrid] call _log;
        private _t = time;
        waitUntil { sleep 2; (call _fnc_mules) isNotEqualTo [] || {time - _t > 60} };
        private _mules = call _fnc_mules;
        format ["%1 mules on the map after %2 s", count _mules, round (time - _t)] call _log;
        {
            private _items = backpackItems _x;
            format ["mule %1 (%2): pack %3, %4 items %5, weapons %6", _forEachIndex, typeOf _x, backpack _x, count _items, _items arrayIntersect _items, weapons _x] call _log;
        } forEach _mules;

        if (_mules isNotEqualTo []) then {
            player setPosATL ((getPosATL (_mules select 0)) getPos [5, random 360]);
            sleep 6;
            {
                format ["mule %1 after reveal: revealed %2, group %3, pack %4, weapons %5", _forEachIndex, _x getVariable ["RW_lr_revealed", false], groupId group _x, backpack _x, weapons _x] call _log;
            } forEach _mules;
            private _holders = (player nearObjects ["GroundWeaponHolder", 40]);
            {
                {
                    private _cargo = getMagazineCargo _x;
                    format ["dropped pack %1: magazines %2, items %3", typeOf _x, _cargo, getItemCargo _x] call _log;
                } forEach (everyBackpack _x);
            } forEach _holders;
            format ["%1 ground holders near the player", count _holders] call _log;

            // 4. Back to data.
            player setPosATL (_hub getPos [10, 0]);
            sleep 20;
            format ["player back at the hub: %1 route mules alive on the map", count (call _fnc_mules)] call _log;
        };
    };
};
format ["finished after %1 s, load marker %2", round (time - _start), call _fnc_load] call _log;
