/*
    Lays one objective site's booby-trap ring when that objective has traps on. The count is rolled here, so a POW
    or HVT decoy gets its own roll of the same settings. The mines count on the parent objective. A completed site
    does not call this. Server only.
*/
params [
    ["_objective", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_pos", [], [[]]],
    ["_label", "", [""]]
];

if (!isServer) exitWith {};
if !(_settings getOrDefault ["traps", false]) exitWith {};

private _min = _settings get "trapCountMin";
private _max = _settings get "trapCountMax";
private _count = _min + floor random ((_max - _min) + 1);
private _inner = _settings get "clearRadius";
private _positions = [
    _pos, _inner, _inner + (_settings get "trapBand"), _settings get "trapClasses", _count, _objective,
    _label, "trapsDetonated", "trapsDisarmed", _settings getOrDefault ["triggerSide", "west"]
] call RW_fnc_btPlace;

_objective set ["trapsPlaced", (_objective get "trapsPlaced") + count _positions];
