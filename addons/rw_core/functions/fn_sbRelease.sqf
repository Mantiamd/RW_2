/*
    Ends a rope. _force is the crash path: it runs from any phase and ignores the release height. The crew abort
    runs only while people are hanging at or below the release height, so it does not drop them from a hover.

    Phase is set to idle before any object is deleted, so a second call (the kill handler and a crew abort, or
    the kill handler twice) cannot run the hoist or the cleanup twice.
*/
params [["_heli", objNull, [objNull]], ["_force", false, [true]], ["_caller", objNull, [objNull]]];

if (!isServer) exitWith {
    _this remoteExec ["RW_fnc_sbRelease", 2];
};
if (isNull _heli) exitWith {};

private _phase = _heli getVariable ["RW_sb_phase", "idle"];
if (_phase isEqualTo "idle") exitWith {};

private _isCrew = false;
if (!isNull _caller) then {
    _isCrew = _caller == driver _heli || {
        (allTurrets _heli) findIf { _heli turretUnit _x == _caller } != -1
    };
};
if (!_force && {!isNull _caller} && {!_isCrew}) exitWith {};
if (!_force && {_phase isNotEqualTo "hanging"}) exitWith {};
if (!_force && {(getPosATL _heli select 2) > (_heli getVariable ["RW_sb_releaseHeight", 8])}) exitWith {
    if (isPlayer _caller) then { ["Too high to release."] remoteExec ["hint", _caller] };
};

_heli setVariable ["RW_sb_phase", "idle", true];
_heli setVariable ["RW_sb_token", (_heli getVariable ["RW_sb_token", 0]) + 1];

private _fnc_clear = {
    params ["_unit", "_harness", "_rope"];
    if (!isNull _rope) then { ropeDestroy _rope };
    if (!isNull _harness) then {
        detach _harness;
        deleteVehicle _harness;
    };
    if (!isNull _unit) then {
        _unit setVariable ["RW_sb_on", false, true];
        ["stop", _unit, _heli, "release"] call RW_fnc_sbFollow;
        if (_force && {isPlayer _unit} && {alive _unit}) then {
            ["The helicopter went down."] remoteExec ["hint", _unit];
        };
        if (!_force && {isPlayer _unit} && {alive _unit}) then {
            ["Released from the rope."] remoteExec ["hint", _unit];
        };
    };
};

{
    [_x select 0, _x select 1, _x select 2] call _fnc_clear;
} forEach (_heli getVariable ["RW_sb_load", []]);
{
    [_x select 0, _x select 1, _x select 2] call _fnc_clear;
} forEach (_heli getVariable ["RW_sb_riders", []]);
{
    if (!isNull _x) then {
        _x setVariable ["RW_sb_on", false, true];
        ["stop", _x, _heli, "release"] call RW_fnc_sbFollow;
    };
} forEach (_heli getVariable ["RW_sb_stowed", []]);

_heli setVariable ["RW_sb_load", []];
_heli setVariable ["RW_sb_riders", []];
_heli setVariable ["RW_sb_stowed", []];
_heli setVariable ["RW_sb_attached", [], true];

private _rope = _heli getVariable ["RW_sb_rope", objNull];
if (!isNull _rope) then { ropeDestroy _rope };
private _helper = _heli getVariable ["RW_sb_helper", objNull];
if (!isNull _helper) then { deleteVehicle _helper };
private _anchor = _heli getVariable ["RW_sb_anchor", objNull];
if (!isNull _anchor) then { deleteVehicle _anchor };
private _hangHelper = _heli getVariable ["RW_sb_hangHelper", objNull];
if (!isNull _hangHelper) then {
    detach _hangHelper;
    deleteVehicle _hangHelper;
};
_heli setVariable ["RW_sb_rope", objNull];
_heli setVariable ["RW_sb_helper", objNull];
_heli setVariable ["RW_sb_anchor", objNull];
_heli setVariable ["RW_sb_anchorPos", []];
_heli setVariable ["RW_sb_hangHelper", objNull];

if (_heli getVariable ["RW_sb_debug", false]) then {
    private _owner = format ["%1:%2", _heli getVariable ["RW_sb_id", ""], netId _heli];
    [_owner, []] call RW_fnc_dbDraw;
    diag_log format ["RW STABO '%1': rope ended (%2).", _heli getVariable ["RW_sb_id", ""], ["released", "destroyed"] select _force];
};
