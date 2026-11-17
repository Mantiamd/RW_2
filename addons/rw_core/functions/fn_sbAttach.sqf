/*
    Clips one unit or bodybag onto a dropped rope. The server checks the phase, the cap and the distance again,
    because the ACE condition is only the menu.
*/
params [["_unit", objNull, [objNull]], ["_heli", objNull, [objNull]], ["_caller", objNull, [objNull]], ["_bag", false, [true]]];

if (!isServer) exitWith {
    _this remoteExec ["RW_fnc_sbAttach", 2];
};
if (isNull _unit || {isNull _heli}) exitWith {};
if (_heli getVariable ["RW_sb_phase", ""] != "dropped") exitWith {
    if (isPlayer _caller) then { ["The rope is not down."] remoteExec ["hint", _caller] };
};
if (_unit getVariable ["RW_sb_on", false]) exitWith {
    if (isPlayer _caller) then { ["Already clipped in."] remoteExec ["hint", _caller] };
};

private _load = _heli getVariable ["RW_sb_load", []];
if (count _load >= (_heli getVariable ["RW_sb_maxAttachments", 8])) exitWith {
    if (isPlayer _caller) then { ["That rope is full."] remoteExec ["hint", _caller] };
};
private _helper = _heli getVariable ["RW_sb_helper", objNull];
if (isNull _helper) exitWith {
    if (isPlayer _caller) then { ["The rope is not ready."] remoteExec ["hint", _caller] };
};

private _ok = true;
if (!_bag && {vehicle _unit != _unit}) then { _ok = false };
if (_ok && {!_bag} && {_caller == _unit}) then {
    private _anchor = _heli getVariable ["RW_sb_anchor", objNull];
    if (isNull _anchor || {_unit distance _anchor > (_heli getVariable ["RW_sb_attachDistance", 6])}) then {
        _ok = false;
    };
};
if (_ok && {!_bag} && {_caller != _unit}) then {
    if !(_unit getVariable ["ACE_isUnconscious", false]) then { _ok = false };
    if (_unit distance _heli > (_heli getVariable ["RW_sb_searchRadius", 50])) then { _ok = false };
};
if (_ok && {_bag} && {_unit distance _heli > (_heli getVariable ["RW_sb_searchRadius", 50])}) then {
    _ok = false;
};
if (!_ok) exitWith {};

private _harness = "RW_sb_Harness" createVehicle (getPosATL _unit);
if (isNull _harness) exitWith {
    if (isPlayer _caller) then { ["Could not clip in."] remoteExec ["hint", _caller] };
};
if (_bag) then {
    _harness attachTo [_unit, [0, 0, 0.2]];
} else {
    _harness attachTo [_unit, [0, 0, 0], "pelvis"];
};
hideObjectGlobal _harness;

private _settings = _heli getVariable ["RW_sb_settings", createHashMap];
private _len = (_settings getOrDefault ["detachDistance", 8]) + 3;
private _rope = ropeCreate [_helper, [0, 0, 0], _harness, [0, 0, 0], _len];
if (isNull _rope) exitWith {
    detach _harness;
    deleteVehicle _harness;
    if (isPlayer _caller) then { ["Could not clip in."] remoteExec ["hint", _caller] };
};

_unit setVariable ["RW_sb_on", true, true];
_load pushBack [_unit, _harness, _rope, _bag];
_heli setVariable ["RW_sb_load", _load];
_heli setVariable ["RW_sb_attached", _load apply { _x select 0 }, true];

if (isPlayer _caller) then {
    private _msg = "Casualty clipped in.";
    if (_caller == _unit) then {
        _msg = "Clipped in. Stay near the anchor.";
    } else {
        if (_bag) then { _msg = "Bodybag clipped in." };
    };
    [_msg] remoteExec ["hint", _caller];
};

if (_heli getVariable ["RW_sb_debug", false]) then {
    diag_log format ["RW STABO '%1': %2 clipped in (%3 on the rope).", _heli getVariable ["RW_sb_id", ""], ["unit", "bodybag"] select _bag, count _load];
};
