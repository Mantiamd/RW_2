/*
    Credits a destroyed aircraft to the Mobile AA crew that brought it down and reports it. The crew gets it when
    one of its men (the gunner) or its gun is the killer. A helicopter that crashes after losing its rotor can
    report itself or nothing as the killer, so then the crew that last fired at it within 30 seconds is credited.
    The gun is deleted when the crew packs, so credit is kept on the objective, not on the gun.
    Server only; called from the EntityKilled handler RW_fnc_maCreate starts.
*/
params [["_aircraft", objNull, [objNull]], ["_killer", objNull, [objNull]], ["_instigator", objNull, [objNull]]];

private _unknown = isNull _killer || {(vehicle _killer) isEqualTo _aircraft};
private _credited = createHashMap;
{
    private _objective = _x;
    private _crew = _objective get "crew";
    private _gun = _objective get "gun";
    private _byCrew = [_instigator, _killer] findIf {
        !isNull _x && {(_x in _crew) || {!isNull _gun && {_x isEqualTo _gun}}}
    } != -1;
    private _byShot = false;
    if (!_byCrew && {_unknown}) then {
        (_objective get "lastAirShot") params ["_time", "_target"];
        _byShot = _target isEqualTo _aircraft && {time - _time <= 30};
    };
    if (_byCrew || {_byShot}) exitWith { _credited = _objective };
} forEach RW_ma_objectives;

if (count _credited == 0) exitWith {};

private _by = _aircraft getVariable ["RW_ma_by", ""];
if (_by isEqualTo "") then {
    private _player = ((crew _aircraft) select { isPlayer _x }) param [0, objNull];
    if (!isNull _player) then { _by = groupId group _player };
};

// Same clock and seconds as contacts, so the backend reads every time in the export the same way.
private _hours = floor dayTime;
private _minutes = floor ((dayTime - _hours) * 60);
private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };

(_credited get "aircraftDowned") pushBack [
    ["class", typeOf _aircraft],
    ["grid", [getPosATL _aircraft] call RW_fnc_posToGrid],
    ["firingGrid", _credited get "grid"],
    ["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]],
    ["seconds", round time],
    ["by", _by]
];
[_credited] call RW_fnc_maReport;

if (_credited get "debug") then {
    diag_log format ["RW Mobile AA '%1': shot down %2 flown by '%3' at grid %4.", _credited get "id", typeOf _aircraft, _by,
        [getPosATL _aircraft] call RW_fnc_posToGrid];
};
