/*
    Records the Time, Date & Weather result under the fixed ID "weather". Called after every applied change and
    again from #rwexport, because the clock keeps running after the last change.

    date and time use the same spelling the import accepts, so the backend can send them back as defaultDate
    and defaultTime. weather is the last applied preset.
*/
if (!isServer || {isNil "RW_wx_settings"}) exitWith {};

private _pad = { if (_this < 10) then { "0" + str _this } else { str _this } };

date params ["_year", "_month", "_day", "_hour", "_minute"];

["weather", [
    ["type", "weather"],
    ["date", format ["%1-%2-%3", _year, _month call _pad, _day call _pad]],
    ["time", format ["%1:%2", _hour call _pad, (floor _minute) call _pad]],
    ["weather", missionNamespace getVariable ["RW_wx_current", ""]]
]] call RW_fnc_setResult;
