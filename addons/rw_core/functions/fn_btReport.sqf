/*
    Records a Booby Trap Area's current outcome for the export, and redraws its debug markers when debug is on.
    Called when it is created, when the traps are placed, and whenever one is detonated or disarmed.
*/
params [["_area", createHashMap, [createHashMap]]];

private _id = _area get "id";
private _status = _area get "status";

[_id, [
    ["type", "boobyTrapArea"],
    ["status", _status],
    ["grid", _area get "grid"],
    ["placed", _area get "placed"],
    ["detonated", _area get "detonated"],
    ["disarmed", _area get "disarmed"]
]] call RW_fnc_setResult;

if !((_area get "settings") get "debug") exitWith {};

private _pos = _area get "pos";
private _settings = _area get "settings";
private _color = ["ColorGreen", "ColorRed"] select (_status == "placed");
private _markers = [
    ["icon", _pos, "mil_warning", _color, format ["Booby Trap %1 (%2)", _id, _status]],
    ["circle", _pos, _settings get "radius", "ColorKhaki"],
    ["circle", _pos, _settings get "triggerRadius", _color]
];
{
    _markers pushBack ["icon", _x, "mil_dot", "ColorRed", ""];
} forEach (_area get "positions");
[_id, _markers] call RW_fnc_dbDraw;
