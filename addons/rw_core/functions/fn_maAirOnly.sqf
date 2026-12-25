/*
    Keeps a Mobile AA gunner from firing at anything but aircraft. Runs for as long as the gun stands, whoever of the
    crew is on it. He goes on watching and aiming on his own; only his trigger is held (disableAI "FIREWEAPON"). It is let
    go while an enemy aircraft the crew knows about is his assigned target, or while the barrel is within 15 degrees of
    one, which leaves room for lead. While the barrel is within 10 degrees of a known ground enemy and of no aircraft,
    it stays held. When an aircraft is known and he is busy with something else, he is told to target it.

    Smarter AA's scripted bursts are always at an aircraft, so the trigger is free during them. A man who leaves the
    gun gets his trigger back, because on foot he fights as normal. Server only; spawned by RW_fnc_maCycle.
*/
params [["_gun", objNull, [objNull]], ["_objective", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

private _weapon = (_gun weaponsTurret [0]) param [0, ""];
if (_weapon == "") then { _weapon = currentWeapon _gun };
private _limit = cos 15;
private _groundLimit = cos 10;
private _man = objNull;
private _locked = false;
private _ordered = false;
private _nextOrder = 0;

private _fnc_lock = {
    params ["_lock"];
    if (_lock isEqualTo _locked) exitWith {};
    _locked = _lock;
    if (_lock) then { _man disableAI "FIREWEAPON" } else { _man enableAI "FIREWEAPON" };
};

while { alive _gun } do {
    private _now = gunner _gun;
    if (_now isNotEqualTo _man) then {
        if (!isNull _man) then { [false] call _fnc_lock };
        _man = _now;
        _locked = false;
        _ordered = false;
        _nextOrder = 0;
    };
    if (alive _man && {!isPlayer _man} && {_man in (_objective get "crew")}) then {
        if ((_gun getVariable ["RW_aa_state", ""]) in ["BLINDFIRE", "AIMEDFIRE"]) exitWith { [false] call _fnc_lock };

        private _known = ((group _man) targets [true, 3000]) apply { [_x] call RW_fnc_maAircraft };
        // Smarter AA has already checked that this one is hostile.
        _known pushBack ([_gun getVariable ["RW_aa_target", objNull]] call RW_fnc_maAircraft);
        _known = (_known arrayIntersect _known) select { alive _x && {(_x distance _gun) < 3000} };

        private _from = eyePos _man;
        private _barrel = _gun weaponDirection _weapon;
        private _target = [assignedTarget _man] call RW_fnc_maAircraft;
        // Waiting for the barrel alone is suspected to be too strict: with no Smarter AA one gun took 38 s to fire at one
        // and the next never did (probe mobileaa_noaa_ded3).
        private _free = (_known findIf { ((_from vectorFromTo (getPosASL _x)) vectorDotProduct _barrel) >= _limit }) != -1;
        if (!_free && {!isNull _target} && {_target in _known}) then {
            _free = (((group _man) targets [true, 1000]) findIf {
                alive _x && {isNull ([_x] call RW_fnc_maAircraft)}
                && {((_from vectorFromTo (getPosASL _x)) vectorDotProduct _barrel) >= _groundLimit}
            }) == -1;
        };
        [!_free] call _fnc_lock;

        if (_known isEqualTo []) then {
            if (_ordered) then { _man doTarget objNull; _ordered = false };
        } else {
            if (time >= _nextOrder && {isNull _target}) then {
                _nextOrder = time + 3;
                _ordered = true;
                _man doTarget (([_known, [], { _x distance _gun }, "ASCEND"] call BIS_fnc_sortBy) select 0);
            };
        };
    };
    sleep 0.2;
};

if (!isNull _man) then { [false] call _fnc_lock };
