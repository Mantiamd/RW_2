/*
    Records a player's death for the Remains system. Called with the EntityKilled arguments on the server.

    A man counts when he is a player as he dies, or was one at the last 2 s gear note (RW_fnc_rmTick), so a
    respawn that runs before this handler doesn't lose him. A headless client doesn't count. A body put back from
    the import is neither, so it is left alone, as is a man who dies inside a Home Base's exclusion cylinder.

    class, loadout and face are read now, because ACE's body bag deletes the corpse. Arma may already have dropped
    his weapons to the ground, so an empty rifle, launcher or pistol slot is filled from the last gear note. ACRE
    radio IDs are taken out (RW_fnc_rdFilterLoadout). The death date and time are the mission's.

    A new id is RM<cycle>-<n>, or RM<n> without a campaign cycle, so it is unique across sessions without the
    backend sending a counter back. Server only.
*/
params [["_unit", objNull, [objNull]]];

if (!isServer || {isNull _unit} || {isNil "RW_rm_tracked"}) exitWith {};
if !(_unit isKindOf "CAManBase") exitWith {};
if (_unit isKindOf "HeadlessClient_F") exitWith {};
// A respawned player may carry his old body's object variables, so the object itself is looked up.
if (RW_rm_tracked findIf { (_x get "obj") isEqualTo _unit } > -1) exitWith {};

private _note = _unit getVariable ["RW_rm_note", []];
private _noted = _note isNotEqualTo [] && {time - (_note select 0) <= 5};
if (!isPlayer _unit && {!_noted}) exitWith {};

private _pos = getPosATL _unit;
private _base = [_pos] call RW_fnc_rmBase;
if (_base isNotEqualTo "") exitWith {
    if (RW_rm_debug) then {
        diag_log format ["RW Remains: a player died inside Home Base '%1', so his body is not recorded.", _base];
    };
};

private _loadout = getUnitLoadout _unit;
if (!(_loadout isEqualType []) || {count _loadout < 10}) then { _loadout = [] };
private _fromNote = [];
if (_noted) then {
    private _before = _note select 1;
    if (_loadout isEqualTo []) then {
        _loadout = +_before;
    } else {
        // 0 rifle, 1 launcher, 2 pistol: an empty array when the slot is empty.
        {
            if ((_loadout select _x) isEqualTo [] && {(_before select _x) isNotEqualTo []}) then {
                _loadout set [_x, +(_before select _x)];
                _fromNote pushBack (["rifle", "launcher", "pistol"] select _x);
            };
        } forEach [0, 1, 2];
    };
};
_loadout = [_loadout] call RW_fnc_rdFilterLoadout;

private _face = face _unit;
if (_face isEqualTo "" && {_noted}) then { _face = _note select 2 };

private _cycle = missionNamespace getVariable ["RW_core_cycle", -1];
private _taken = (RW_rm_tracked apply { _x get "id" }) + (RW_rm_removed apply { _x select 0 });
private _id = "";
while { _id isEqualTo "" || {_id in _taken} } do {
    _id = if (_cycle isEqualType 0 && {_cycle >= 0}) then { format ["RM%1-%2", _cycle, RW_rm_next] } else { format ["RM%1", RW_rm_next] };
    RW_rm_next = RW_rm_next + 1;
};

([] call RW_fnc_snClock) params ["_date", "_time"];

private _entry = createHashMapFromArray [
    ["id", _id],
    ["kind", "body"],
    ["class", typeOf _unit],
    ["unitClass", typeOf _unit],
    ["loadout", _loadout],
    ["face", _face],
    ["pos", _pos],
    ["dir", getDir _unit],
    ["diedDate", _date],
    ["diedTime", _time],
    ["obj", _unit]
];

[_entry] call RW_fnc_rmTrack;

if (RW_rm_debug) then {
    diag_log format ["RW Remains: recorded %1, a %2 body at %3, died %4 %5, face %6, %7.", _id, typeOf _unit,
        _pos apply { round _x }, _date, _time, _face,
        ["weapons as read at death", format ["%1 from the gear noted before death", _fromNote joinString " and "]] select (_fromNote isNotEqualTo [])];
};

[] call RW_fnc_rmReport;
