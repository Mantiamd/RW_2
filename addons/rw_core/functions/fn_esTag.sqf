/*
    Rolls one unit against the supply chance, once, on the machine that owns it. A later change of owner only
    rearms a unit that was already sabotaged. Players and AI crew are left alone.

    The side is stored on the unit because a dead unit reports as civilian, and a plant on the body has to
    know who he was.
*/
params [["_unit", objNull, [objNull]]];

if (isNull _unit || {!local _unit} || {!(_unit isKindOf "CAManBase")}) exitWith {};
if (isPlayer _unit || {_unit getVariable ["RW_ac_crew", false]}) exitWith {};

private _fnc_arm = {
    if (!alive _unit || {_unit getVariable ["RW_es_armed", false]}) exitWith {};
    if !(_unit getVariable ["RW_es_sabotaged", false]) exitWith {};
    // Local only. The flag does not follow the unit, so the next owner adds its own handler.
    _unit setVariable ["RW_es_armed", true];
    private _id = _unit addEventHandler ["Fired", {
        params ["_unit", "_weapon", "_muzzle"];
        [_unit, _weapon, _muzzle] call RW_fnc_esFired;
    }];
    _unit setVariable ["RW_es_firedId", _id];
};

if (_unit getVariable ["RW_es_rolled", false]) exitWith { call _fnc_arm };

private _settings = missionNamespace getVariable "RW_es_settings";
if (isNil "_settings" || {!alive _unit}) exitWith {};

private _target = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "side"));
if !((side group _unit) isEqualTo _target) exitWith {};

private _chance = _settings get "chance";
private _sabotaged = _chance > 0 && {random 100 <= _chance};

_unit setVariable ["RW_es_rolled", true, true];
_unit setVariable ["RW_es_sabotaged", _sabotaged, true];
_unit setVariable ["RW_es_side", side group _unit, true];

call _fnc_arm;

if (_settings get "debug") then {
    diag_log format ["RW Eldest Son: %1 is %2.", typeOf _unit, ["clean", "sabotaged"] select _sabotaged];
};
