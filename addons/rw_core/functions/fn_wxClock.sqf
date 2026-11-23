/*
    Clock for a time setting as [hour, minute], or [] when the text is not a clock. Accepts the named presets
    (dawn, morning, noon, afternoon, dusk, night, midnight) and "HH:MM" on a 24-hour clock. "none" and "" return [].
*/
params [["_text", "", [""]]];

private _hour = switch (toLower _text) do {
    case "dawn": { 5 };
    case "morning": { 8 };
    case "noon": { 12 };
    case "afternoon": { 15 };
    case "dusk": { 19 };
    case "night": { 22 };
    case "midnight": { 0 };
    default { -1 };
};
if (_hour >= 0) exitWith { [_hour, 0] };

// splitString on the digits leaves nothing when the text is digits only.
private _isDigits = { _this != "" && {(_this splitString "0123456789") isEqualTo []} };

private _parts = _text splitString ":";
if (count _parts != 2) exitWith { [] };
_parts params ["_h", "_m"];
if (!(_h call _isDigits) || {!(_m call _isDigits)} || {count _h > 2} || {count _m != 2}) exitWith { [] };

_hour = parseNumber _h;
private _minute = parseNumber _m;
if (_hour > 23 || {_minute > 59}) exitWith { [] };

[_hour, _minute]
