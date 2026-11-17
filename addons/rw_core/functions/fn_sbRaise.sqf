/*
    Raises a dropped rope. With nobody clipped in, the rope is put away. With people on it, the phase becomes
    "hanging" before the ground gear is deleted, and a token is stored so an older hoist timer cannot fire
    after Pull up or a second raise.

    A null caller is the break-distance hoist. A player must be crew or a ground request.
*/
params [["_heli", objNull, [objNull]], ["_caller", objNull, [objNull]]];

if (!isServer) exitWith {
    _this remoteExec ["RW_fnc_sbRaise", 2];
};
if (isNull _heli || {!alive _heli}) exitWith {};
if (_heli getVariable ["RW_sb_phase", ""] != "dropped") exitWith {};

private _isCrew = false;
if (!isNull _caller) then {
    _isCrew = _caller == driver _heli || {
        (allTurrets _heli) findIf { _heli turretUnit _x == _caller } != -1
    };
};
private _isGround = false;
if (!isNull _caller && {vehicle _caller == _caller}) then {
    private _pilot = driver _heli;
    if (!isNull _pilot && {!isPlayer _pilot} && {([side group _caller, side group _pilot] call BIS_fnc_sideIsFriendly)}) then {
        private _alt = (getPosATL _heli select 2) - (getPosATL _caller select 2);
        _isGround = _caller distance2D _heli <= (_heli getVariable ["RW_sb_groundRadius", 50])
            && {_alt >= (_heli getVariable ["RW_sb_groundMin", 5])}
            && {_alt <= (_heli getVariable ["RW_sb_groundMax", 50])};
    };
};
if (!isNull _caller && {!_isCrew} && {!_isGround}) exitWith {
    if (isPlayer _caller) then { ["You cannot raise that rope."] remoteExec ["hint", _caller] };
};

private _fnc_clearGround = {
    private _rope = _heli getVariable ["RW_sb_rope", objNull];
    if (!isNull _rope) then { ropeDestroy _rope };
    private _helper = _heli getVariable ["RW_sb_helper", objNull];
    if (!isNull _helper) then { deleteVehicle _helper };
    private _anchor = _heli getVariable ["RW_sb_anchor", objNull];
    if (!isNull _anchor) then { deleteVehicle _anchor };
    _heli setVariable ["RW_sb_rope", objNull];
    _heli setVariable ["RW_sb_helper", objNull];
    _heli setVariable ["RW_sb_anchor", objNull];
    _heli setVariable ["RW_sb_anchorPos", []];
};

private _fnc_mark = {
    if !(_heli getVariable ["RW_sb_debug", false]) exitWith {};
    private _owner = format ["%1:%2", _heli getVariable ["RW_sb_id", ""], netId _heli];
    private _phase = _heli getVariable ["RW_sb_phase", "idle"];
    private _markers = [];
    if (_phase != "idle") then {
        _markers = [["icon", getPosATL _heli, "mil_dot", "ColorWhite", format ["STABO %1", _phase]]];
    };
    [_owner, _markers] call RW_fnc_dbDraw;
};

private _load = _heli getVariable ["RW_sb_load", []];
private _held = _load select { !isNull (_x select 0) };
if (_held isEqualTo []) exitWith {
    _heli setVariable ["RW_sb_phase", "idle", true];
    _heli setVariable ["RW_sb_load", []];
    _heli setVariable ["RW_sb_attached", [], true];
    call _fnc_clearGround;
    call _fnc_mark;
    if (isPlayer _caller) then { ["Rope retrieved."] remoteExec ["hint", _caller] };
    if (_heli getVariable ["RW_sb_debug", false]) then {
        diag_log format ["RW STABO '%1': rope retrieved.", _heli getVariable ["RW_sb_id", ""]];
    };
};

private _token = (_heli getVariable ["RW_sb_token", 0]) + 1;
_heli setVariable ["RW_sb_token", _token];
_heli setVariable ["RW_sb_phase", "hanging", true];
_heli setVariable ["RW_sb_attached", [], true];

{
    private _old = _x select 2;
    if (!isNull _old) then { ropeDestroy _old };
} forEach _held;
call _fnc_clearGround;

private _hangHelper = "RW_sb_Helper" createVehicle (getPosATL _heli);
_hangHelper allowDamage false;
_hangHelper setFuel 0;
_hangHelper engineOn false;
hideObjectGlobal _hangHelper;
_hangHelper attachTo [_heli, [0, 0, -1]];
_heli setVariable ["RW_sb_hangHelper", _hangHelper];

// First person hangs 3 m under the helicopter. Each further person is 1 m lower, so they are not inside each other.
private _riders = [];
private _z = -3;
{
    _x params ["_unit", "_harness", "_oldRope", "_bag"];
    if (!isNull _unit) then {
        if (!isNull _harness) then {
            detach _harness;
            if (_bag) then {
                _harness attachTo [_unit, [0, 0, 0.2]];
            } else {
                _harness attachTo [_unit, [0, 0, 0], "pelvis"];
            };
        };
        private _unitRope = objNull;
        if (!isNull _harness) then {
            _unitRope = ropeCreate [_hangHelper, [0, 0, 0], _harness, [0, 0, 0], abs _z + 1];
        };
        ["start", _unit, _heli, _z] call RW_fnc_sbFollow;
        if (!_bag && {isPlayer _unit}) then {
            ["Hanging under the helicopter."] remoteExec ["hint", _unit];
        };
        _riders pushBack [_unit, _harness, _unitRope, _bag, _z];
        _z = _z - 1;
    };
} forEach _held;

_heli setVariable ["RW_sb_load", []];
if (_riders isEqualTo []) exitWith {
    _heli setVariable ["RW_sb_phase", "idle", true];
    detach _hangHelper;
    deleteVehicle _hangHelper;
    _heli setVariable ["RW_sb_hangHelper", objNull];
    call _fnc_mark;
};

_heli setVariable ["RW_sb_riders", _riders];
call _fnc_mark;

private _settings = _heli getVariable ["RW_sb_settings", createHashMap];
[
    {
        params ["_heli", "_token"];
        if (isNull _heli) exitWith {};
        if (_heli getVariable ["RW_sb_phase", ""] != "hanging") exitWith {};
        if (_heli getVariable ["RW_sb_token", 0] != _token) exitWith {};
        [_heli] call RW_fnc_sbBoard;
    },
    [_heli, _token],
    _settings getOrDefault ["hoistTime", 30]
] call CBA_fnc_waitAndExecute;

if (_heli getVariable ["RW_sb_debug", false]) then {
    diag_log format ["RW STABO '%1': %2 hanging. Hoist in %3s.", _heli getVariable ["RW_sb_id", ""], count _riders, _settings getOrDefault ["hoistTime", 30]];
};
