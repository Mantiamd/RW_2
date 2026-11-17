/*
    Credits a destroyed aircraft to Smarter AA when a managed gun or its crew killed it, and reports the kill.
    A helicopter that crashes after losing its rotor can report itself or nothing as the killer, so when the killer
    is unknown the gun that most recently fired at it within killCreditTime seconds is credited. Server only;
    called from the module's EntityKilled handler.
*/
params [["_aircraft", objNull, [objNull]], ["_killer", objNull, [objNull]], ["_instigator", objNull, [objNull]]];

private _s = RW_aa_settings;

private _gun = objNull;
{
    if (!isNull _x && {(vehicle _x) in RW_aa_guns}) exitWith { _gun = vehicle _x };
} forEach [_instigator, _killer];

private _unknown = isNull _killer || {(vehicle _killer) isEqualTo _aircraft};
if (isNull _gun && {_unknown}) then {
    private _latest = -1;
    {
        (_x getVariable ["RW_aa_firedAt", [-1, objNull]]) params ["_time", "_target"];
        if (_target isEqualTo _aircraft && {time - _time <= (_s get "killCreditTime")} && {_time > _latest}) then {
            _latest = _time;
            _gun = _x;
        };
    } forEach RW_aa_guns;
};

if (isNull _gun) exitWith {};

private _by = _aircraft getVariable ["RW_aa_by", ""];
if (_by isEqualTo "") then {
    private _player = ((crew _aircraft) select { isPlayer _x }) param [0, objNull];
    if (!isNull _player) then { _by = groupId group _player };
};

// Same clock and seconds as contacts, so the backend reads every time in the export the same way.
private _hours = floor dayTime;
private _minutes = floor ((dayTime - _hours) * 60);
private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };

(RW_aa_result get "kills") pushBack [
    ["class", typeOf _aircraft],
    ["grid", [getPosATL _aircraft] call RW_fnc_posToGrid],
    ["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]],
    ["seconds", round time],
    ["by", _by]
];
[] call RW_fnc_aaReport;

if (_s get "debug") then {
    diag_log format ["RW Smarter AA: %1 at grid %2 shot down %3 flown by '%4'.",
        typeOf _gun, [getPosATL _gun] call RW_fnc_posToGrid, typeOf _aircraft, _by];
};
