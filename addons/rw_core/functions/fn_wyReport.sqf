/*
    Records a Waterway Ambush site's current outcome for the export, and redraws its debug markers when debug is on.
    Called whenever it changes. The status is only reported: the backend decides from it whether to send the site again.
*/
params [["_site", createHashMap, [createHashMap]]];

private _id = _site get "id";
private _status = _site get "status";

[_id, [
    ["type", "waterwayAmbush"],
    ["status", _status],
    ["mode", _site get "mode"],
    ["springCause", _site get "springCause"],
    ["signal", _site get "signal"],
    ["spawnCount", _site get "spawnCount"],
    ["groupSize", _site get "groupSize"],
    ["detected", _site get "detected"],
    ["kia", _site get "kia"],
    ["enemyKilled", _site get "enemyKilled"],
    ["contacts", _site get "contacts"]
]] call RW_fnc_setResult;

if !((_site get "settings") get "debug") exitWith {};

private _pos = _site get "pos";
private _color = ["ColorGrey", "ColorGreen", "ColorOrange", "ColorRed", "ColorBlack"] select
    (["inactive", "armed", "waiting", "sprung", "wiped"] find _status);
private _markers = [
    ["icon", _pos, "mil_ambush", _color, format ["Waterway Ambush %1 (%2)", _id, _status]]
];
if (_status == "armed") then {
    _markers pushBack ["circle", _pos, (_site get "settings") get "triggerRadius", _color];
};

// The channel and the kill zone stay blue so they stay distinct from the ambush line.
private _axis = _site get "axisDir";
if (!isNil "_axis") then {
    _markers pushBack ["line", [_pos getPos [30, (_axis + 180) mod 360], _pos getPos [30, _axis]], "ColorBlue"];
};
private _banks = _site get "banks";
if (count _banks == 2) then {
    _markers pushBack ["line", [(_banks select 0) select 0, (_banks select 1) select 0], "ColorBlue"];
};

private _line = _site get "line";
if (_line isNotEqualTo []) then {
    _line params ["_center", "_faceDir", "_slots"];
    if (count _slots >= 2) then { _markers pushBack ["line", _slots, _color] };
    _markers pushBack ["icon", _center, "mil_triangle", _color, _site get "mode", _faceDir];
};
[_id, _markers] call RW_fnc_dbDraw;
