/*
    Builds one recon photo from the subjects _unit's machine found in frame (see RW_fnc_phShot). The server checks
    each again (still there, within reach of the photographer, hostile to him) and reads its facts itself, so the
    record never relies on the client's word for what a subject is. Returns an empty hashmap when recon photos are
    off or nothing is left, else a hashmap with:
        subjects   one hashmap per subject: id (netId), class, kind, side, faction, state, moving, crew, grid
        summary    plain words for the player's hint, without classnames ("troops and enemy dead")
        takenBy, takenAt, grid (the photographer's), facing
    Server only; called by RW_fnc_phPhoto.
*/
params [["_unit", objNull, [objNull]], ["_subjects", [], [[]]], ["_facing", 0, [0]]];

if (isNil "RW_photograph_reconRange" || {_subjects isEqualTo []}) exitWith { createHashMap };

private _ownSide = side group _unit;
// The slack covers movement while the message travels.
private _range = RW_photograph_reconRange + 10;
private _sideNames = createHashMapFromArray [[east, "east"], [west, "west"], [independent, "independent"]];

private _list = [];
private _words = [];
{
    private _object = _x;
    if (isNull _object || {_unit distance _object > _range}) then { continue };

    private _isMan = _object isKindOf "CAManBase";
    private _alive = alive _object;
    private _crew = if (_isMan) then { 0 } else { { alive _x } count (crew _object) };
    private _side = if (_alive && {_isMan || {_crew > 0}}) then {
        [side group _object, side _object] select !_isMan
    } else {
        [east, west, independent] param [getNumber (configOf _object >> "side"), sideUnknown]
    };
    if !(_side in _sideNames) then { continue };
    if ((_side getFriend _ownSide) >= 0.6) then { continue };

    private _kind = switch (true) do {
        case _isMan: { "man" };
        case (_object isKindOf "StaticWeapon"): { "static" };
        case (_object isKindOf "Air"): { "air" };
        case (_object isKindOf "Ship"): { "boat" };
        default { "vehicle" };
    };

    _list pushBack createHashMapFromArray [
        ["id", netId _object],
        ["class", typeOf _object],
        ["kind", _kind],
        ["side", _sideNames get _side],
        ["faction", getText (configOf _object >> "faction")],
        ["state", ["dead", "alive"] select _alive],
        ["moving", _alive && {(speed _object) > 3}],
        ["crew", _crew],
        ["grid", [getPosATL _object] call RW_fnc_posToGrid]
    ];

    _words pushBackUnique (switch (true) do {
        case (!_alive && {_isMan}): { "enemy dead" };
        case (!_alive): { "wrecks" };
        case _isMan: { "troops" };
        case (_kind == "static"): { "weapons" };
        case (_kind == "air"): { "aircraft" };
        case (_kind == "boat"): { "boats" };
        default { "vehicles" };
    });
} forEach _subjects;

if (_list isEqualTo []) exitWith { createHashMap };

private _summary = if (count _words == 1) then {
    _words select 0
} else {
    format ["%1 and %2", (_words select [0, count _words - 1]) joinString ", ", _words select (count _words - 1)]
};

private _hours = floor dayTime;
private _minutes = floor ((dayTime - _hours) * 60);
private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };

createHashMapFromArray [
    ["subjects", _list],
    ["summary", _summary],
    ["takenBy", groupId group _unit],
    ["takenAt", [["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]], ["seconds", round time]]],
    ["grid", [getPosATL _unit] call RW_fnc_posToGrid],
    ["facing", _facing]
]
