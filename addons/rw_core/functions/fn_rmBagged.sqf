/*
    ACE's ace_placedInBodyBag event on the server: [body, resting place, is grave, medic]. ACE raises it from the
    machine where the body is local, after it has made the bag and before its own server handler hides the body
    and later deletes it.

    A tracked body put in a bag becomes that bag: same id, class, unitClass, loadout, face and date of death, so
    the bag keeps what the deleted corpse can no longer tell. A bag made from any other body isn't tracked.
    A tracked body or bag buried in an ACE grave is listed as gone: the grave isn't kept.

    The bag is created on the medic's machine. If its object hasn't reached the server yet, the nearest untagged
    body bag within 5 m of where the body lay is taken a second later; until then RW_fnc_rmTick leaves the entry
    alone. Server only.
*/
params [["_target", objNull, [objNull]], ["_bag", objNull, [objNull]], ["_isGrave", false, [false]]];

if (!isServer || {isNil "RW_rm_tracked"} || {isNull _target}) exitWith {};

private _index = RW_rm_tracked findIf { (_x get "obj") isEqualTo _target };
if (_index < 0) exitWith {};
private _entry = RW_rm_tracked select _index;

if (_isGrave) exitWith {
    [_entry, "gone", ""] call RW_fnc_rmRemove;
    [] call RW_fnc_rmReport;
};

private _fnc_take = {
    params ["_entry", "_bag"];
    _entry deleteAt "bagging";
    _entry set ["obj", _bag];
    _entry set ["kind", "bag"];
    _entry set ["class", typeOf _bag];
    _bag setVariable ["RW_rm_id", _entry get "id", true];
    // A bag made on a client can reach the server before its position does, reading near [0,0,0] (remains probe
    // 20261211_232556: RM1-1 at [1,1,0]). ACE puts the bag where the body lay, so the body's last position stays
    // unless the bag already reads close to it; RW_fnc_rmTick reads the bag again 2 s later.
    ([_bag, _entry] call RW_fnc_rmPos) params ["_pos", "_dir", "_ok"];
    if (_ok && {(_pos distance2D (_entry get "pos")) < 10}) then { _entry set ["pos", _pos]; _entry set ["dir", _dir] };
    if (RW_rm_debug) then {
        diag_log format ["RW Remains: %1 is now a %2 at %3.", _entry get "id", typeOf _bag, (_entry get "pos") apply { round _x }];
    };
    [] call RW_fnc_rmReport;
};

if (!isNull _bag) exitWith { [_entry, _bag] call _fnc_take };

_entry set ["bagging", time];
[{
    params ["_entry", "_fnc_take"];
    if !("bagging" in _entry) exitWith {};
    private _near = (nearestObjects [_entry get "pos", ["ACE_bodyBagObject"], 5]) select { isNil { _x getVariable "RW_rm_id" } };
    if (_near isEqualTo []) exitWith {
        _entry deleteAt "bagging";
        if (RW_rm_debug) then {
            diag_log format ["RW Remains: %1 was put in a body bag the server never saw.", _entry get "id"];
        };
    };
    [_entry, _near select 0] call _fnc_take;
}, [_entry, _fnc_take], 1] call CBA_fnc_waitAndExecute;
