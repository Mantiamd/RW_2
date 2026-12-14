/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: nothing of Civilian Activity spawns inside a Home Base's
    exclusion area (stage 1 of the Home Base exclusion work; the reported fault was civilians in base buildings).
    1. Registers Home Base PB_Base through the real homeBase handler, centred on the catalog village
       L16_CA_Village's (Tien Giang 04140450) home farthest from its centre, with an exclusion radius that stops
       20 m short of the centre (at most 120 m). So at least one home is inside and the centre stays outside.
    2. Starts the village through the real handler at 10:00 and checks its plan: every home, fishing spot, field
       centre and placed object outside the base, and how many homes were left out (the "left out" warning).
    3. Moves the player 400 m west, outside the base, so the village wakes. For 150 s it records where each resident
       is when first seen (his spawn spot) and checks it is outside the base. Residents walking in later are
       stage 3 and only logged.
    4. Registers Booby Trap Area PB_Traps centred on the base's east edge (radius 80 m, 12 traps, trigger radius
       900 m so the player 400 m west of the village sets it) and checks no trap is inside the base.
    5. A wide picture from above (rw_hbspawn_overview.png) with the base centre in view.
    Logs "RWT PROBE ..." lines with PASS or FAIL, then a summary and "done".
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _clientId = owner player;
if (!isMultiplayer) then { _clientId = 0 };
private _fails = 0;
private _fnc_check = {
    params ["_ok", "_text"];
    if (!_ok) then { _fails = _fails + 1 };
    format ["%1: %2", ["FAIL", "PASS"] select _ok, _text] call _log;
};

private _date = date;
setDate [_date select 0, _date select 1, _date select 2, 10, 0];

private _id = "L16_CA_Village";
private _entry = [_id] call RWT_fnc_entry;
private _instruction = [+(_entry get "instruction")] call RW_fnc_pairsToHashMap;
private _centre = [_instruction get "grid"] call RW_fnc_gridToPos;
// The base is centred on the village's home farthest from its centre, with a radius that stops 20 m short of the
// centre: at least one home is inside (so the "left out" warning must come) and the centre stays outside (stage 2
// would move the village otherwise). The 160 m east spot of the first run covered no home (probe_hbspawn_ded1).
private _villageRadius = _instruction getOrDefault ["radius", 150];
private _allHomes = [_centre, _villageRadius] call RW_fnc_caHomes;
private _far = objNull;
{
    private _b = _x get "building";
    if (isNull _far || {(_b distance2D _centre) > (_far distance2D _centre)}) then { _far = _b };
} forEach _allHomes;
private _basePos = _centre getPos [160, 90];
private _radius = 120;
private _expectLeftOut = false;
if (!isNull _far && {(_far distance2D _centre) >= 50}) then {
    _basePos = getPosATL _far;
    _radius = (round ((_far distance2D _centre) - 20)) min 120;
    _expectLeftOut = true;
};
format ["%1 home(s) within %2 m before the base; farthest %3 m from the centre -> base radius %4 m, 'left out' expected %5",
    count _allHomes, _villageRadius, if (isNull _far) then { -1 } else { round (_far distance2D _centre) }, _radius, _expectLeftOut] call _log;
private _handlers = missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap];

[createHashMapFromArray [["type", "homeBase"], ["id", "PB_Base"], ["grid", [_basePos] call RW_fnc_posToGrid], ["exclusionRadius", _radius]]] call (_handlers get "homeBase");
private _base = (missionNamespace getVariable ["RW_hb_areas", []]) select { (_x select 0) isEqualTo "PB_Base" };
if (_base isEqualTo []) exitWith { "FAIL: PB_Base was not registered" call _log; "done" call _log };
_basePos = (_base select 0) select 1;
format ["PB_Base at %1, exclusion %2 m; village centre %3 is %4 m from it; %5 base(s) registered",
    [_basePos] call RW_fnc_posToGrid, (_base select 0) select 3, [_centre] call RW_fnc_posToGrid, round (_centre distance2D _basePos),
    count RW_hb_areas] call _log;
private _fnc_inBase = { (_this distance2D _basePos) <= _radius };

// 2. The plan.
[_instruction] call (_handlers get "civilianActivity");
private _village = (missionNamespace getVariable ["RW_ca_villages", []]) select { (_x get "id") isEqualTo _id };
if (_village isEqualTo []) exitWith { "FAIL: the village was not created" call _log; "done" call _log };
_village = _village select 0;
private _settings = _village get "settings";
private _homes = _village get "homeMarkers";
private _warned = (missionNamespace getVariable ["RW_core_warnings", []]) select { "left out" in (_x select 1) };
format ["village: %1 home(s), %2 resident(s), %3 fishing spot(s), %4 field(s), %5 object(s); warning: %6",
    count _homes, count (_village get "residents"), count (_settings get "spots"), count (_settings get "fields"),
    count (_village getOrDefault ["objects", []]), if (_warned isEqualTo []) then { "none" } else { (_warned select 0) select 1 }] call _log;
[(_homes findIf { _x call _fnc_inBase }) < 0, format ["no home inside the base (%1 homes)", count _homes]] call _fnc_check;
[(_village get "residents") findIf { (_x get "home") call _fnc_inBase } < 0, "no resident's bed inside the base"] call _fnc_check;
[((_settings get "spots") findIf { _x call _fnc_inBase }) < 0, "no fishing spot inside the base"] call _fnc_check;
[((_settings get "fields") findIf { (_x get "pos") call _fnc_inBase }) < 0, "no field centre inside the base"] call _fnc_check;
private _objects = _village getOrDefault ["objects", []];
[(_objects findIf { (getPosATL _x) call _fnc_inBase }) < 0, format ["no placed object inside the base (%1 objects)", count _objects]] call _fnc_check;
if (_expectLeftOut) then {
    [_warned isNotEqualTo [], "the 'left out' warning was raised (the base is centred on one of the village's homes)"] call _fnc_check;
} else {
    format ["info: no home 50 m or more from the centre, so the base covers none and the 'left out' check is skipped (warning: %1)", _warned isNotEqualTo []] call _log;
};

// 3. Spawn spots.
RWT_tp setPosATL (_centre getPos [400, 270]);
private _seen = createHashMap;
private _t = time;
while { time - _t < 150 } do {
    {
        private _unit = _x get "unit";
        if (!isNull _unit && {!((netId _unit) in _seen)}) then {
            _seen set [netId _unit, [_x get "job", getPosATL _unit]];
        };
    } forEach (_village get "residents");
    sleep 2;
};
private _spawnedIn = (values _seen) select { (_x select 1) call _fnc_inBase };
format ["%1 resident(s) seen; jobs %2", count _seen, (values _seen) apply { _x select 0 }] call _log;
[count _seen > 0, "residents spawned"] call _fnc_check;
[_spawnedIn isEqualTo [], format ["no resident appeared inside the base (%1 did: %2)", count _spawnedIn, _spawnedIn apply { [_x select 0, [_x select 1] call RW_fnc_posToGrid] }]] call _fnc_check;
private _inNow = (_village get "residents") select { !isNull (_x get "unit") && {(getPosATL (_x get "unit")) call _fnc_inBase} };
format ["information: %1 resident(s) inside the base at the end (walking in is stage 3)", count _inNow] call _log;

// 4. A Booby Trap Area centred on the base's east edge: half of its 80 m ring is inside the base.
private _trapPos = _basePos getPos [_radius, 90];
[createHashMapFromArray [["type", "boobyTrapArea"], ["id", "PB_Traps"], ["grid", [_trapPos] call RW_fnc_posToGrid],
    ["triggerSide", "west"], ["radius", 80], ["countMin", 12], ["countMax", 12], ["triggerRadius", 900], ["tripFlare", false], ["debug", true]]]
    call (_handlers get "boobyTrapArea");
private _area = (missionNamespace getVariable ["RW_bt_areas", []]) select { (_x get "id") isEqualTo "PB_Traps" };
private _areaRow = if (_area isEqualTo []) then { createHashMap } else { _area select 0 };
_t = time;
waitUntil { sleep 1; (_areaRow getOrDefault ["status", ""]) isEqualTo "placed" || {time - _t > 30} };
private _traps = _areaRow getOrDefault ["positions", []];
format ["trap area at %1: status %2, %3 trap(s) placed", [_trapPos] call RW_fnc_posToGrid, _areaRow getOrDefault ["status", "<no area>"], count _traps] call _log;
[_traps isNotEqualTo [], "traps were placed"] call _fnc_check;
[(_traps findIf { _x call _fnc_inBase }) < 0, format ["no trap inside the base (%1 inside)", { _x call _fnc_inBase } count _traps]] call _fnc_check;

// 5. Overview picture.
RWP_shot = nil;
[[_basePos], {
    params ["_look"];
    waitUntil { sleep 0.5; !isNull findDisplay 46 };
    private _eye = (_look getPos [120, 200]) vectorAdd [0, 0, 160];
    private _cam = "camera" camCreate _eye;
    _cam camSetPos _eye;
    _cam camSetTarget _look;
    _cam cameraEffect ["internal", "back"];
    _cam camCommit 0;
    sleep 3;
    screenshot "rw_hbspawn_overview.png";
    sleep 1;
    _cam cameraEffect ["terminate", "back"];
    camDestroy _cam;
    [[], { RWP_shot = true }] remoteExec ["call", 2];
}] remoteExec ["spawn", _clientId];
_t = time;
waitUntil { sleep 1; !isNil "RWP_shot" || {time - _t > 60} };

format ["summary: %1 fail(s)", _fails] call _log;
"done" call _log;
