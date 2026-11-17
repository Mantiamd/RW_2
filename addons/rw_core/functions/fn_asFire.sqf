/*
    Trigger activation. The cooldown starts now, then the sound waits the delay plus up to half of that again
    so a zone someone is standing in does not tick on an even interval.
*/
params [["_trigger", objNull, [objNull]], ["_units", [], [[]]]];

if (!isServer || {isNull _trigger}) exitWith {};

private _zone = _trigger getVariable ["RW_as_zone", createHashMap];
private _settings = _zone get "settings";
if (isNil "_settings") exitWith {};

private _source = [_units, _zone] call RW_fnc_asSource;
if (isNull _source) exitWith {};

_trigger setVariable ["RW_as_last", time];

private _delay = _settings get "delay";
[{
    params ["_zone", "_source"];
    [_zone, _source] call RW_fnc_asPlay;
}, [_zone, _source], _delay + random (_delay * 0.5)] call CBA_fnc_waitAndExecute;
