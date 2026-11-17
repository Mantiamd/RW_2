/*
    Pulls hanging units into the cabin. The phase becomes "boarding" before anyone is moved, so the hoist timer
    and Pull up cannot both run. A null caller is the timer. A player must be crew.

    Bodybags are attached in the cabin and kept. Living units board one at a time so two of them do not take
    the same seat. A full cabin puts that unit on the ground.
*/
params [["_heli", objNull, [objNull]], ["_caller", objNull, [objNull]]];

if (!isServer) exitWith {
    _this remoteExec ["RW_fnc_sbBoard", 2];
};
if (isNull _heli || {!alive _heli}) exitWith {};
if (_heli getVariable ["RW_sb_phase", ""] != "hanging") exitWith {};

private _isCrew = false;
if (!isNull _caller) then {
    _isCrew = _caller == driver _heli || {
        (allTurrets _heli) findIf { _heli turretUnit _x == _caller } != -1
    };
};
if (!isNull _caller && {!_isCrew}) exitWith {};

_heli setVariable ["RW_sb_phase", "boarding", true];
_heli setVariable ["RW_sb_token", (_heli getVariable ["RW_sb_token", 0]) + 1];

if (_heli getVariable ["RW_sb_debug", false]) then {
    private _owner = format ["%1:%2", _heli getVariable ["RW_sb_id", ""], netId _heli];
    [_owner, [["icon", getPosATL _heli, "mil_dot", "ColorWhite", "STABO boarding"]]] call RW_fnc_dbDraw;
};

private _fnc_finish = {
    params ["_heli"];
    if (isNull _heli || {_heli getVariable ["RW_sb_phase", ""] != "boarding"}) exitWith {};
    _heli setVariable ["RW_sb_phase", "idle", true];
    _heli setVariable ["RW_sb_riders", []];
    private _hangHelper = _heli getVariable ["RW_sb_hangHelper", objNull];
    if (!isNull _hangHelper) then {
        detach _hangHelper;
        deleteVehicle _hangHelper;
    };
    _heli setVariable ["RW_sb_hangHelper", objNull];
    if (_heli getVariable ["RW_sb_debug", false]) then {
        private _owner = format ["%1:%2", _heli getVariable ["RW_sb_id", ""], netId _heli];
        [_owner, []] call RW_fnc_dbDraw;
        diag_log format ["RW STABO '%1': hoist complete.", _heli getVariable ["RW_sb_id", ""]];
    };
};

private _live = [];
private _stowed = _heli getVariable ["RW_sb_stowed", []];
private _slot = count _stowed;
{
    _x params ["_unit", "_harness", "_rope", "_bag"];
    if (_bag) then {
        if (!isNull _rope) then { ropeDestroy _rope };
        if (!isNull _harness) then {
            detach _harness;
            deleteVehicle _harness;
        };
        if (!isNull _unit) then {
            _unit setVariable ["RW_sb_on", false, true];
            ["stop", _unit, _heli, "stow", [0, 1.2, -0.6 - (_slot * 0.15)]] call RW_fnc_sbFollow;
            _stowed pushBack _unit;
            _slot = _slot + 1;
        };
    } else {
        _live pushBack _x;
    };
} forEach (_heli getVariable ["RW_sb_riders", []]);
_heli setVariable ["RW_sb_stowed", _stowed];
_heli setVariable ["RW_sb_riders", _live];

if (_live isEqualTo []) exitWith {
    [_heli] call _fnc_finish;
};

private _last = count _live - 1;
{
    _x params ["_unit", "_harness", "_rope"];
    [
        {
            params ["_heli", "_unit", "_harness", "_rope", "_finish", "_isLast"];
            if (isNull _heli || {_heli getVariable ["RW_sb_phase", ""] != "boarding"}) exitWith {};
            if (!isNull _rope) then { ropeDestroy _rope };
            if (!isNull _harness) then {
                detach _harness;
                deleteVehicle _harness;
            };
            if (!isNull _unit) then {
                _unit setVariable ["RW_sb_on", false, true];
                private _how = "ground";
                if (alive _unit && {alive _heli}) then { _how = "cargo" };
                ["stop", _unit, _heli, _how] call RW_fnc_sbFollow;
                private _left = (_heli getVariable ["RW_sb_riders", []]) select { (_x select 0) != _unit };
                _heli setVariable ["RW_sb_riders", _left];
            };
            if (_isLast) then { [_heli] call _finish };
        },
        [_heli, _unit, _harness, _rope, _fnc_finish, _forEachIndex == _last],
        _forEachIndex * 1.5
    ] call CBA_fnc_waitAndExecute;
} forEach _live;
