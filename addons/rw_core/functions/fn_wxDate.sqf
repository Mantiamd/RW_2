/*
    Calendar date for a date setting as [year, month, day], or [] when the text is not a date.
    The format is "YYYY-MM-DD"; month and day may drop the leading zero. The day must exist in that month,
    leap years included. "none" and "" return [].
*/
params [["_text", "", [""]]];

private _isDigits = { _this != "" && {(_this splitString "0123456789") isEqualTo []} };

private _parts = _text splitString "-";
if (count _parts != 3) exitWith { [] };
_parts params ["_y", "_m", "_d"];
if (_parts findIf { !(_x call _isDigits) } != -1 || {count _y != 4} || {count _m > 2} || {count _d > 2}) exitWith { [] };

private _year = parseNumber _y;
private _month = parseNumber _m;
private _day = parseNumber _d;
if (_month < 1 || {_month > 12} || {_day < 1}) exitWith { [] };

private _leap = (_year % 4 == 0 && {_year % 100 != 0}) || {_year % 400 == 0};
private _days = [31, [28, 29] select _leap, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31] select (_month - 1);
if (_day > _days) exitWith { [] };

[_year, _month, _day]
