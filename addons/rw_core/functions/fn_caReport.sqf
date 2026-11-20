/*
    Records a Civilian Activity village's current outcome for the export. Called whenever it changes.
    killsBySide counts resident deaths by the killer's side, as Civilian Traffic does; "none" is a death with no
    killer. killsByJob counts them by job. intelGiven lists what residents told players and events lists the latest
    deaths, both capped. "conversations" counts residents a player has talked to, once per player.
    With debug on, also redraws the village's markers, which only change when the village activates or deactivates.
*/
params [["_village", createHashMap, [createHashMap]]];

private _id = _village get "id";
private _settings = _village get "settings";
private _bySide = _village get "killsBySide";
private _byJob = _village get "killsByJob";
private _residents = _village get "residents";

if (_settings get "debug") then {
    private _color = ["ColorGrey", "ColorCivilian"] select (_village get "active");
    private _markers = [
        ["circle", _village get "centre", _settings get "radius", _color],
        ["icon", _village get "centre", "mil_dot", _color, format ["Civilians %1", _id]]
    ];
    { _markers pushBack ["icon", _x, "mil_dot", _color, "", 0, 0.5] } forEach (_village get "homeMarkers");
    { _markers pushBack ["icon", _x get "pos", "mil_box", "ColorYellow", format ["Field %1", _forEachIndex + 1], _x get "dir", 0.6] } forEach (_settings get "fields");
    { _markers pushBack ["icon", _x, "mil_pickup", "ColorBlue", "Fishing", 0, 0.8] } forEach (_settings get "spots");
    [_id, _markers] call RW_fnc_dbDraw;
};

[_id, [
    ["type", "civilianActivity"],
    ["status", ["inactive", "active"] select (_village get "active")],
    ["grid", _village get "grid"],
    ["population", count _residents],
    ["alive", { !(_x get "dead") } count _residents],
    ["civiliansKilled", _village get "civiliansKilled"],
    ["killsBySide", (keys _bySide) apply { [_x, _bySide get _x] }],
    ["killsByJob", (keys _byJob) apply { [_x, _byJob get _x] }],
    ["conversations", _village get "conversations"],
    ["refused", _village get "refused"],
    ["intelGiven", _village get "intelGiven"],
    ["events", _village get "events"]
]] call RW_fnc_setResult;
