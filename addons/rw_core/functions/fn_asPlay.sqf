/*
    Plays one of the zone's sounds at an ASL position near the unit who set it off. A dead unit falls back to the
    zone, still raised by the origin height. Addon files are played once on the server, which every client hears.
    A mission file is sent as a relative path and played locally, because getMissionPath differs per computer.
*/
params [["_zone", createHashMap, [createHashMap]], ["_source", objNull, [objNull]]];

if (!isServer) exitWith {};

private _settings = _zone get "settings";
if (isNil "_settings") exitWith {};

private _sounds = _settings get "sounds";
if (_sounds isEqualTo []) exitWith {};

(selectRandom _sounds) params ["_kind", "_path"];

private _dir = random 360;
private _dist = _settings get "originDistance";
private _lift = _settings get "originHeight";
private _asl = if (!isNull _source && {alive _source}) then {
    getPosASL _source
} else {
    AGLToASL (_zone get "pos")
};
_asl = [
    (_asl select 0) + (sin _dir * _dist),
    (_asl select 1) + (cos _dir * _dist),
    (_asl select 2) + _lift
];

private _volume = _settings get "volume";
private _pitch = 0.94 + random 0.12;
private _distance = _settings get "soundDistance";

if (_kind == "mission") then {
    [_path, _asl, _volume, _pitch, _distance] remoteExecCall ["RW_fnc_asPlayLocal", 0];
} else {
    playSound3D [_path, objNull, false, _asl, _volume, _pitch, _distance];
};

if (_settings get "debug") then {
    diag_log format ["RW Ambient Sound '%1': playing %2 at %3.", _zone get "id", _path, _asl];
};
