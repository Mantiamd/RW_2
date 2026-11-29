/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated]: the footprint system (RW_fnc_initFootprints,
    RW_fnc_ftServerLoop, RW_fnc_ftDraw) on the RW_Test catalog patrols L01_FP_Trail and L01_AP_North (Tien Giang).
    1. Starts L01_FP_Trail (cached, breaks off so it keeps walking) and waits 120 s with the player far away. Logs
       how many prints it laid as data, their footwear, and any on water or within 4 m of a paved road or bridge.
    2. Asks the client what it holds (count received, count drawn: should be none this far off).
    3. Puts the player on the newest print. The client logs how many prints it drew within 30 m, the first panel's
       texture, height and direction / up vectors (is it lying face up?), and takes two screenshots: from above and
       from eye height 4 m back.
    4. The patrol comes onto the map; after 60 s logs whether the group on the map adds prints and how far the
       newest is from its leader.
    5. Starts L01_AP_North with a Viet Cong unit class (the first scope-2 OPFOR man class naming "vc" or "nlf"),
       brings it on, and after 60 s logs its prints' footwear (should be sandal or bare) next to the Foot Patrol's
       (boot).
    6. Ages every print past 45 minutes, waits for the expiry pass, and logs the server and client counts.
    7. Moves the player 300 m off and logs that the client deleted every drawn panel.
    Screenshots go to the test player's profile as rw_footprints_*.png.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3, footprint store %4", isMultiplayer, isDedicated, name player, !isNil "RW_ft_store"] call _log;
player setCaptive true;
player allowDamage false;
if (isNil "RW_ft_store") exitWith { "RW_ft_store is missing: RW_fnc_initFootprints did not run on the server" call _log };
private _hub = getPosATL player;
private _texNames = ["boot", "sandal", "bare"];
private _handlers = missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap];

private _fnc_prints = {
    params ["_prefix"];
    (keys RW_ft_store) select { (_x find _prefix) == 0 }
};
private _fnc_summary = {
    params ["_label", "_prefix"];
    private _keys = [_prefix] call _fnc_prints;
    private _tex = [0, 0, 0];
    private _water = 0;
    private _paved = 0;
    {
        (RW_ft_store get _x) params ["_px", "_py", "", "_tiles", "_t"];
        _tex set [_t, (_tex select _t) + 1];
        if (surfaceIsWater [_px, _py]) then { _water = _water + 1 };
        if (([_px, _py] nearRoads 4) findIf { (getRoadInfo _x) params ["_type", "", "", "", "", "", "", "", "_bridge"]; _type in ["ROAD", "MAIN ROAD"] || {_bridge} } != -1) then { _paved = _paved + 1 };
    } forEach _keys;
    format ["%1: %2 prints for %3 (%4 in all); boot %5, sandal %6, bare %7; on water %8, at a paved road or bridge %9", _label, count _keys, _prefix,
        count RW_ft_store, _tex select 0, _tex select 1, _tex select 2, _water, _paved] call _log;
    _keys
};
private _fnc_newest = {
    params ["_keys"];
    private _best = "";
    { if (_best isEqualTo "" || {(RW_ft_time get _x) > (RW_ft_time get _best)}) then { _best = _x } } forEach _keys;
    _best
};

// Runs on the test player's machine: what it holds and draws, optionally with screenshots of a spot.
private _clientLook = {
    params ["_label", "_spot"];
    private _lines = [];
    private _held = if (isNil "RW_ft_c") then { -1 } else { count RW_ft_c };
    private _drawn = if (isNil "RW_ft_obj") then { -1 } else { count RW_ft_obj };
    private _panels = 0;
    if (_drawn > 0) then { { _panels = _panels + count _y } forEach RW_ft_obj };
    _lines pushBack format ["%1 client: holds %2 prints, %3 drawn as %4 panels", _label, _held, _drawn, _panels];
    if (_drawn > 0) then {
        private _first = (values RW_ft_obj) select 0 select 0;
        _lines pushBack format ["%1 client: first panel %2, texture %3, %4 m above terrain, vectorDir %5, vectorUp %6", _label, typeOf _first,
            (getObjectTextures _first) param [0, "?"], ((getPosATL _first) select 2) toFixed 3, vectorDir _first, vectorUp _first];
    };
    if (_spot isNotEqualTo []) then {
        {
            _x params ["_shot", "_eye", "_look"];
            private _cam = "camera" camCreate _eye;
            _cam camSetPos _eye;
            _cam camSetTarget _look;
            _cam cameraEffect ["internal", "back"];
            _cam camCommit 0;
            sleep 2;
            screenshot format ["rw_footprints_%1.png", _shot];
            sleep 1;
            _cam cameraEffect ["terminate", "back"];
            camDestroy _cam;
            _lines pushBack format ["%1 client: screenshot rw_footprints_%2.png requested", _label, _shot];
        } forEach [
            ["above", ASLToAGL ((AGLToASL _spot) vectorAdd [0.5, -0.5, 3]), _spot],
            ["eye", (_spot getPos [4, 200]) vectorAdd [0, 0, 1.7], _spot]
        ];
    };
    [[_lines], {
        { diag_log text ("RWT PROBE " + _x) } forEach (_this select 0);
        missionNamespace setVariable ["RWP_lookDone", true];
    }] remoteExec ["call", 2];
};
private _fnc_look = {
    params ["_label", ["_spot", []]];
    missionNamespace setVariable ["RWP_lookDone", false];
    [[_label, _spot], _clientLook] remoteExec ["spawn", player];
    private _t = time;
    waitUntil { sleep 0.5; (missionNamespace getVariable ["RWP_lookDone", false]) || {time - _t > 25} };
    if !(missionNamespace getVariable ["RWP_lookDone", false]) then { format ["%1: no answer from the client after 25 s", _label] call _log };
};

// 1. A cached Foot Patrol walking as data.
private _fpEntry = ["L01_FP_Trail"] call RWT_fnc_entry;
private _fp = [+(_fpEntry get "instruction")] call RW_fnc_pairsToHashMap;
_fp set ["breaks", false];
[_fp] call (_handlers get "footPatrol");
"started L01_FP_Trail (cached, breaks off)" call _log;
sleep 120;
private _fpKeys = ["cached FP after 120 s", "fp:L01_FP_Trail|"] call _fnc_summary;

// 2. The client far away.
["far"] call _fnc_look;
if (_fpKeys isEqualTo []) exitWith { "no Foot Patrol prints were laid while cached, stopping" call _log };

// 3. On the newest print.
private _newest = [_fpKeys] call _fnc_newest;
(RW_ft_store get _newest) params ["_nx", "_ny", "_ndir", "_ntiles", "_ntex"];
format ["newest print %1 at %2, dir %3, %4 tiles, %5", _newest, [[_nx, _ny]] call RW_fnc_posToGrid, _ndir, _ntiles, _texNames select _ntex] call _log;
player setPosATL ([_nx, _ny] getPos [2, _ndir + 180]);
sleep 4;
["on the print", [_nx, _ny, 0]] call _fnc_look;

// 4. On the map.
private _t = time;
waitUntil { sleep 2; (allGroups findIf { (_x getVariable ["RW_ftKey", ""]) isEqualTo "fp:L01_FP_Trail" }) != -1 || {time - _t > 60} };
private _group = grpNull;
{ if ((_x getVariable ["RW_ftKey", ""]) isEqualTo "fp:L01_FP_Trail") exitWith { _group = _x } } forEach allGroups;
if (isNull _group) then {
    "the Foot Patrol did not come onto the map within 60 s" call _log;
} else {
    private _before = count (["fp:L01_FP_Trail|"] call _fnc_prints);
    player setPosATL ((leader _group) getPos [80, random 360]);
    sleep 60;
    private _keys = ["FP on the map after 60 s", "fp:L01_FP_Trail|"] call _fnc_summary;
    private _n = [_keys] call _fnc_newest;
    private _gap = -1;
    if (_n isNotEqualTo "") then { _gap = round ((leader _group) distance2D ((RW_ft_store get _n) select [0, 2])) };
    format ["FP on the map: %1 new prints in 60 s, newest %2 m from the leader, group tex %3", (count _keys) - _before,
        _gap, _group getVariable ["RW_ftTex", -1]] call _log;
};

// 5. An Area Patrol of Viet Cong.
private _vcClass = "";
{
    private _c = configName _x;
    private _s = "_" + (toLower _c) + "_";
    if (getNumber (_x >> "scope") == 2 && {getNumber (_x >> "side") == 0} && {_c isKindOf "CAManBase"} && {(_s find "_vc_") >= 0 || {(_s find "nlf") >= 0}}) exitWith { _vcClass = _c };
} forEach ("true" configClasses (configFile >> "CfgVehicles"));
format ["Viet Cong class found: %1", [_vcClass, "none"] select (_vcClass isEqualTo "")] call _log;
private _apEntry = ["L01_AP_North"] call RWT_fnc_entry;
private _ap = [+(_apEntry get "instruction")] call RW_fnc_pairsToHashMap;
if (_vcClass isNotEqualTo "") then { _ap set ["unitClassnames", [_vcClass]] };
[_ap] call (_handlers get "areaPatrol");
private _apPos = [_ap get "grid"] call RW_fnc_gridToPos;
// A captive counts as civilian, so the Area Patrol's WEST trigger would never see him (the first run's miss).
// He stays unhurt (allowDamage false).
player setCaptive false;
player setPosATL (_apPos getPos [350, random 360]);
_t = time;
waitUntil { sleep 2; (allGroups findIf { (_x getVariable ["RW_ftKey", ""]) isEqualTo "ap:L01_AP_North" }) != -1 || {time - _t > 90} };
private _apGroup = grpNull;
{ if ((_x getVariable ["RW_ftKey", ""]) isEqualTo "ap:L01_AP_North") exitWith { _apGroup = _x } } forEach allGroups;
if (isNull _apGroup) then {
    "the Area Patrol did not spawn within 90 s" call _log;
} else {
    format ["Area Patrol on the map: %1 men, classes %2", count units _apGroup, (units _apGroup) apply { typeOf _x }] call _log;
    sleep 60;
    ["AP after 60 s", "ap:L01_AP_North|"] call _fnc_summary;
    format ["AP group tex %1 (%2)", _apGroup getVariable ["RW_ftTex", -1], _texNames param [_apGroup getVariable ["RW_ftTex", -1], "none"]] call _log;
};
player setCaptive true;

// 6. Expiry.
{ RW_ft_time set [_x, time - 2800] } forEach (keys RW_ft_time);
private _aged = +(keys RW_ft_time);
private _agedAt = time;
"every print aged past 45 minutes" call _log;
sleep 35;
format ["after the expiry pass: server holds %1 prints, %2 of them aged ones (the rest laid in the last %3 s)", count RW_ft_store,
    { _x in RW_ft_store } count _aged, round (time - _agedAt)] call _log;
["after expiry"] call _fnc_look;

// 7. Walking away.
player setPosATL (_hub getPos [10, 0]);
sleep 4;
["back at the hub"] call _fnc_look;
"done" call _log;
