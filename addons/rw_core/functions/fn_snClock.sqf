/*
    Returns the mission date and clock as ["YYYY-MM-DD", "HH:MM"], the same spelling as the weather result.
*/
private _pad = { if (_this < 10) then { "0" + str _this } else { str _this } };
date params ["_year", "_month", "_day", "_hour", "_minute"];
[
    format ["%1-%2-%3", _year, _month call _pad, _day call _pad],
    format ["%1:%2", _hour call _pad, (floor _minute) call _pad]
]
