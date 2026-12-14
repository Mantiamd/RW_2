/*
    Sets up one Waterway Ambush site. Server only.

    Deviation: no RW_fnc_spawnScheduler. The line is planned here, from the river rather than from a player's
    direction of travel, and it re-arms when players leave before it springs. The scheduler can give neither.
    Ambush groups stay on the server, not a headless client: the spring checks run here and the groups live for
    minutes.

    The channel is measured first (RW_fnc_wyReach). A site that is not on a river at most 55 m wide is skipped
    before it claims an ID, the same as a site with no units. One bank is then chosen and the line is planned
    (RW_fnc_wySlots). It stands 10 m back from the deep water if it can, so the men are off the shoreline, then
    8 and 6 m, and then the other bank. Group size, the B40 slot and the automatic rifleman slot are rolled once
    here, so a re-armed site comes back as the same line.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 100, format ["Waterway Ambush '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

private _label = format ["Waterway Ambush '%1'", _id];
private _info = createHashMap;
private _reach = [_pos, RW_fnc_wyWater, 55, 80, 60, 4, _info] call RW_fnc_wyReach;
if (_reach isEqualTo []) exitWith {
    private _width = _info getOrDefault ["width", 0];
    private _length = _info getOrDefault ["length", 0];
    private _detail = switch (_info getOrDefault ["reason", ""]) do {
        case "wide": { format ["the channel is %1 m wide, over the 55 m maximum", _width] };
        case "narrow": { format ["the channel is %1 m wide, under the 4 m minimum", _width] };
        case "short": { format ["the water is %1 m wide but only %2 m long within 60 m each way, so it reads as a pond or a bend", _width, _length] };
        default {
            // A river that looks deep enough in game may still fail the 0.3 m rule, so report the deepest surface
            // water nearby. Without it this warning cannot tell "no river" from "a river the depth test rejects".
            private _deepest = 1e10;
            for "_r" from 0 to 80 step 4 do {
                for "_a" from 0 to 345 step 15 do {
                    private _probe = [(_pos select 0) + (sin _a) * _r, (_pos select 1) + (cos _a) * _r, 0];
                    if (surfaceIsWater _probe) then { _deepest = _deepest min (getTerrainHeightASL _probe) };
                    if (_r == 0) exitWith {};
                };
            };
            if (_deepest > 1e9) then {
                "there is no surface water within 80 m"
            } else {
                format ["the deepest surface water within 80 m has ground %1 m from sea level, and waterway water needs -0.3 m or lower", (round (_deepest * 100)) / 100]
            }
        };
    };
    [format ["%1 has no usable river channel here (%2), so it was skipped.", _label, _detail]] call RW_fnc_warn;
};

_reach params ["_waterPos", "_axisDir", "_width", "_bankA", "_bankB"];

private _size = (_settings get "minGroupSize") + floor random ((_settings get "maxGroupSize") - (_settings get "minGroupSize") + 1);
private _banks = [_bankA, _bankB];
if (random 1 < 0.5) then { _banks = [_bankB, _bankA] };

// Each rejected layout counts the check that stopped it. wySlots stops at the first failing man, so a count is
// layouts, not men.
private _fails = createHashMapFromArray [["water", 0], ["building", 0], ["solid", 0], ["aim", 0], ["view", 0], ["obstacle", 0]];
private _viewSample = "";
private _fnc_fail = {
    _fails set [_this, (_fails get _this) + 1];
    false
};

private _line = [];
{
    private _bank = _x;
    private _inland = _bank select 1;
    private _face = (_inland + 180) mod 360;
    {
        private _setback = _x;
        // A slot has to see the water from a crouch. Prone on a bank lip cannot, which is why the line kneels.
        private _fnc_slotOk = {
            params ["_slot"];
            if (_slot call RW_fnc_wyWater) exitWith { "water" call _fnc_fail };
            // Slope is not checked while we find which bank test rejects these rivers. A crouched line can
            // fire from a moderate slope. Put the 0.85 normal test back if men end up on cliffs.
            private _ground = AGLToASL _slot;
            private _hits = lineIntersectsSurfaces [_ground vectorAdd [0, 0, 25], _ground vectorAdd [0, 0, 0.2], objNull, objNull, true, -1, "GEOM", "NONE"];
            if (_hits findIf { ((_x select 2) isKindOf "Building") || {(_x select 3) isKindOf "Building"} } != -1) exitWith { "building" call _fnc_fail };
            // Units are placed exactly on the slot, so one standing in a trunk, rock or wall would clip into it.
            // Bushes are left out on purpose: a man inside one is concealed.
            if (nearestTerrainObjects [_slot, ["TREE", "SMALL TREE", "ROCK", "ROCKS", "WALL"], 0.7, false, true] isNotEqualTo []) exitWith { "solid" call _fnc_fail };
            // Aim at mid-channel, where boats run. A point at the foot of the bank made every sight line dive over
            // the bank lip. Heights are ASL from the terrain and sea level, not AGL over water, so the tide cannot
            // push the target under the riverbed.
            private _aim = _slot getPos [_setback + _width / 2, _face];
            if !(_aim call RW_fnc_wyWater) exitWith { "aim" call _fnc_fail };
            private _eye = [_slot select 0, _slot select 1, (getTerrainHeightASL _slot) + 1.1];
            private _target = [_aim select 0, _aim select 1, ((getTerrainHeightASL _aim) max 0) + 1];
            if (terrainIntersectASL [_eye, _target]) exitWith {
                if (_viewSample isEqualTo "") then {
                    _viewSample = format ["ground %1 m, target %2 m at %3 m out", (round ((getTerrainHeightASL _slot) * 10)) / 10, (round ((_target select 2) * 10)) / 10, round (_slot distance2D _aim)];
                };
                "view" call _fnc_fail
            };
            // terrainIntersectASL ignores objects, so a trunk or rock in his line of fire is caught here. Bushes
            // may have fire geometry but do not stop him seeing or shooting the boat, so they do not count.
            private _blocks = lineIntersectsSurfaces [_eye, _target, objNull, objNull, true, -1, "FIRE", "NONE"];
            if (_blocks isNotEqualTo []) then {
                private _bushes = nearestTerrainObjects [_slot, ["BUSH"], _setback + _width / 2 + 2, false, true];
                _blocks = _blocks select { !isNull (_x select 2) && {!((_x select 2) in _bushes)} };
            };
            if (_blocks isNotEqualTo []) exitWith { "obstacle" call _fnc_fail };
            true
        };
        _line = [_bank, _axisDir, _size, _fnc_slotOk, _setback] call RW_fnc_wySlots;
        if (_line isNotEqualTo []) exitWith {};
    } forEach [10, 8, 6];
    if (_line isNotEqualTo []) exitWith {};
} forEach _banks;

if (_line isEqualTo []) exitWith {
    private _total = 0;
    { _total = _total + _y } forEach _fails;
    [format ["%1 has no bank the line can stand on in a %2 m wide channel (%3 layouts rejected: %4 had a man in waterway water, %5 under a building, %6 in a tree, rock or wall, %7 not facing waterway water, %8 with the bank blocking his view, %9 with a tree, rock or wall in his line of fire), so it was skipped.",
        _label, _width, _total, _fails get "water", _fails get "building", _fails get "solid", _fails get "aim", _fails get "view", _fails get "obstacle"]] call RW_fnc_warn;
    if ((_settings get "debug") && {_viewSample != ""}) then {
        diag_log format ["RW Waterway Ambush '%1': first blocked view had %2.", _id, _viewSample];
    };
};

if !([_id, "Waterway Ambush"] call RW_fnc_claimId) exitWith {};

private _armed = random 100 < (_settings get "activationChance");

private _b40Slot = -1;
if ((_settings get "b40Classname") != "" && {random 100 < (_settings get "b40Chance")}) then {
    _b40Slot = floor random _size;
};
private _autoSlot = -1;
if ((_settings get "autoRifleClassnames") isNotEqualTo []) then {
    private _open = [];
    for "_i" from 0 to (_size - 1) do {
        if (_i != _b40Slot) then { _open pushBack _i };
    };
    if (_open isNotEqualTo []) then { _autoSlot = selectRandom _open };
};

private _site = createHashMapFromArray [
    ["id", _id],
    ["pos", _waterPos],
    ["settings", _settings],
    ["status", ["inactive", "armed"] select _armed],
    ["mode", "bank"],
    ["springCause", ""],
    ["signal", ""],
    ["spawnCount", 0],
    ["groupSize", 0],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["group", grpNull],
    ["line", _line],
    ["axisDir", _axisDir],
    ["width", _width],
    ["banks", [_bankA, _bankB]],
    ["b40Slot", _b40Slot],
    ["autoSlot", _autoSlot]
];
[_site] call RW_fnc_wyReport;

if (_settings get "debug") then {
    diag_log format ["RW Waterway Ambush '%1': %2 at grid %3, river %4 m wide on axis %5, %6 ambushers (chance %7 percent).",
        _id, _site get "status", [_waterPos] call RW_fnc_posToGrid, _width, _axisDir, _size, _settings get "activationChance"];
};

if (!_armed) exitWith {};

if (isNil "RW_wy_sites") then { RW_wy_sites = [] };
RW_wy_sites pushBack _site;

if (isNil "RW_wy_handler") then {
    RW_wy_handler = [{ [] call RW_fnc_wyTick }, 1] call CBA_fnc_addPerFrameHandler;
};
