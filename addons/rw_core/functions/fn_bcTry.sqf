/*
    Two jobs, because the trigger lives on the server and the man may be local to a headless client.

    A trigger calls this on the server. A failed chance does nothing and the repeating trigger tries again
    after the side leaves. A success marks him armed and applies the pistol where he is local.

    "hold" reapplies the disguise where he is local: own group of the unit side, no weapon, no walk, standing.
    "arm" gives him the pistol where he is local, puts his group into combat, and has him fire at the nearest
    trigger-side man. He was careless until the draw, so that man is not a known target yet. LAMBS reinforce
    turns on only then, so a nearby fight cannot pull the disguise into it.
*/
private _head = _this param [0, objNull];

if (_head isEqualTo "hold") exitWith {
    _this params ["_mode", "_unit", "_sideName", "_hold", "_stand"];
    if (local _unit && {alive _unit}) then {
        private _wanted = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find _sideName);
        private _group = group _unit;
        // His own group, so one man drawing does not drag a neighbour who has not drawn yet.
        if (isNull _group || {(side _group) isNotEqualTo _wanted} || {count units _group > 1}) then {
            private _own = createGroup [_wanted, true];
            [_unit] joinSilent _own;
            if (!isNull _group && {units _group isEqualTo []}) then { deleteGroup _group };
        };

        // Only the first time: when he changes owner later, his magazines are the intel he was given since.
        if !(_unit getVariable ["RW_bc_stripped", false]) then {
            _unit setVariable ["RW_bc_stripped", true, true];
            removeAllWeapons _unit;
            { _unit removeMagazine _x } forEach magazines _unit;
        };
        _unit allowFleeing 0;
        _unit setBehaviour "CARELESS";
        _unit setCombatMode "BLUE";
        if (_hold) then {
            _unit disableAI "MOVE";
            _unit disableAI "PATH";
        };
        if (_stand) then { _unit setUnitPos "UP" };
    };
};

if (_head isEqualTo "arm") exitWith {
    _this params ["_mode", "_unit", "_weapon", "_magazine", "_magazineCount", "_lambs", "_debug", ["_sideName", "west"], ["_distance", 5]];
    if (local _unit && {alive _unit}) then {
        for "_i" from 1 to _magazineCount do { _unit addMagazine _magazine };
        _unit addWeapon _weapon;
        _unit selectWeapon _weapon;

        // His own behaviour only raises the pistol. The group has to enter combat or it never orders him to fire.
        private _group = group _unit;
        _group setBehaviourStrong "COMBAT";
        _group setCombatMode "RED";
        _unit enableAI "MOVE";
        _unit enableAI "PATH";
        // Forced standing would keep him upright in the fight, so he can take cover once he has drawn.
        _unit setUnitPos "AUTO";
        if (_lambs) then { _group setVariable ["lambs_danger_enableGroupReinforce", true, true] };

        private _hostile = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find _sideName);
        private _targets = (_unit nearEntities ["CAManBase", (_distance max 1) + 5]) select {
            alive _x && {_x != _unit} && {side group _x == _hostile} && {!(_x getVariable ["RW_cd_disguised", false])}
        };
        private _target = objNull;
        private _nearest = 1e10;
        {
            _group reveal [_x, 4];
            private _away = _unit distance _x;
            if (_away < _nearest) then {
                _nearest = _away;
                _target = _x;
            };
        } forEach _targets;
        if (!isNull _target) then {
            _unit doTarget _target;
            _unit doFire _target;
        };

        if (_debug) then {
            diag_log format ["RW Bad Civi: %1 drew %2 and engaged %3.", name _unit, _weapon, [name _target, "nobody"] select (isNull _target)];
        };
    };
};

params [["_trigger", objNull, [objNull]]];
if (!isServer || {isNull _trigger}) exitWith {};

private _unit = _trigger getVariable ["RW_bc_unit", objNull];
if (isNull _unit || {!alive _unit} || {_unit getVariable ["RW_bc_armed", false]}) exitWith {};
// A prisoner or an unconscious man draws nothing. The trigger tries again the next time the side comes near.
if (_unit getVariable ["ace_captives_isHandcuffed", false] || {_unit getVariable ["ACE_isUnconscious", false]}) exitWith {};

private _settings = _trigger getVariable ["RW_bc_settings", createHashMap];
if (random 100 >= (_settings get "chance")) exitWith {
    if (_settings get "debug") then {
        diag_log format ["RW Bad Civi '%1': %2 chance roll failed.", _settings getOrDefault ["id", ""], name _unit];
    };
};

_unit setVariable ["RW_bc_armed", true, true];
_unit setVariable ["RW_bc_hold", false, true];
_unit setVariable ["RW_bc_stand", false, true];
deleteVehicle _trigger;

private _arm = ["arm", _unit, _settings get "weapon", _settings get "magazine", _settings get "magazineCount", _settings getOrDefault ["lambsReinforce", false], _settings get "debug", _settings get "triggerSide", _settings get "detectionDistance"];
if (local _unit) then { _arm call RW_fnc_bcTry } else { _arm remoteExec ["RW_fnc_bcTry", _unit] };
