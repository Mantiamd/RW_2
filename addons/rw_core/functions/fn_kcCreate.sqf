/*
    Places one Kit Carson and records his initial export result. Server only.

    A synced living AI unit is used as the body. With none, the person in the settings is spawned at _pos. Either
    way he is disarmed, moved to a civilian group and held in place, so a synced soldier does not stay hostile and
    does not walk off the composition. There is no kcSpawn: the person and the composition are placed once here,
    the same way an Intel Turn-In places its object, rather than by RW_fnc_spawnScheduler.

    Each conversation line can be bought once per mission session, by anyone on the server. The bought lines live
    on this hashmap and are not read back from a later import.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};
if !([_id, "Kit Carson"] call RW_fnc_claimId) exitWith {};

private _unit = _settings get "unit";
private _dir = _settings get "direction";
if (!isNull _unit) then { _dir = getDir _unit };

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
// An Eden unit is checked where it stands, which need not be the module's spot.
private _was = if (isNull _unit) then { _pos } else { getPosATL _unit };
_pos = [_was, "ground", 25, format ["Kit Carson '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};
if (!isNull _unit && {(_was distance2D _pos) > 1}) then { _unit setPosATL _pos };

if (isNull _unit) then {
    private _person = _settings get "person";
    if (isNil "_person") exitWith {};

    private _group = createGroup [civilian, true];
    _unit = _group createUnit [_person get "class", _pos, [], 0, "NONE"];
    _unit setPosATL _pos;
    _unit setDir _dir;

    private _loadout = _person get "loadout";
    if (_loadout isNotEqualTo []) then {
        // Arsenal templates can carry a baked ACRE radio ID, and two units sharing one ID break each other's radios.
        _loadout = [_loadout] call RW_fnc_rdFilterLoadout;
        _unit setUnitLoadout _loadout;
    };

    if ([_person get "name", _person get "face", _person get "speaker"] findIf { _x isNotEqualTo "" } != -1) then {
        [_unit, _person get "name", _person get "face", _person get "speaker"] remoteExec ["RW_fnc_objectiveIdentity", 0, _unit];
    };
};

if (isNull _unit) exitWith {};

// Logged for replay checks, but not tagged with RW_fnc_tagFrom: the air and prisoner results must not count him.
[_id, [_unit]] call RW_fnc_tagLog;

// Weapons go after the loadout so neither the class gear nor a custom loadout arms him. Magazines, binoculars and
// rangefinders stay. He joins a civilian group when he was not already one, and he is captive so the side he left
// does not shoot him for leaving it. Movement AI stays off so he remains at the composition.
{ _unit removeWeapon _x } forEach ([primaryWeapon _unit, handgunWeapon _unit, secondaryWeapon _unit] select { _x isNotEqualTo "" });
private _throw = configFile >> "CfgWeapons" >> "Throw";
private _throwables = [];
{ _throwables append ((getArray (_throw >> _x >> "magazines")) apply { toLower _x }) } forEach getArray (_throw >> "muzzles");
{
    private _magazine = _x select 0;
    if ((toLower _magazine) in _throwables) then { _unit removeMagazines _magazine };
} forEach magazinesAmmoFull _unit;

if (side group _unit != civilian) then {
    private _group = createGroup [civilian, true];
    _unit joinSilent _group;
};
_unit setCaptive true;
_unit setBehaviour "CARELESS";
_unit allowFleeing 0;
_unit setUnitPos "UP";
{ _unit disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM"];

private _stand = getPosATL _unit;
private _entries = _settings get "composition";
if (_entries isNotEqualTo [] || {(_settings get "clearRadius") > 0}) then {
    [_entries, _stand, _dir, _settings] call RW_fnc_objectiveSite;
};

private _lines = _settings get "lines";
private _informant = createHashMapFromArray [
    ["id", _id],
    ["status", "active"],
    ["grid", [_stand] call RW_fnc_posToGrid],
    ["pos", _stand],
    ["unit", _unit],
    ["lines", _lines],
    ["heard", []],
    ["actionText", _settings get "actionText"],
    ["greeting", _settings get "greeting"],
    ["demand", _settings get "demand"],
    ["items", _settings get "items"],
    ["refusal", _settings get "refusal"],
    ["depleted", _settings get "depleted"],
    ["debug", _settings get "debug"]
];

_unit setVariable ["RW_kc", _informant];
_unit setVariable ["RW_kitCarson", _id, true];
// The menu is an array because a hashmap cannot be broadcast. Clients only need the choice text and its requirements.
_unit setVariable ["RW_kc_menu", [
    _informant get "actionText",
    _informant get "greeting",
    _informant get "demand",
    _informant get "refusal",
    _informant get "depleted",
    _lines apply { [_x get "id", _x get "text", _x get "requires"] }
], true];
_unit setVariable ["RW_kc_heard", [], true];

_unit addEventHandler ["Killed", {
    params ["_unit"];
    private _informant = _unit getVariable "RW_kc";
    if (isNil "_informant" || {(_informant get "status") == "dead"}) exitWith {};
    _informant set ["status", "dead"];
    if (_informant get "debug") then {
        diag_log format ["RW Kit Carson '%1': the informant died.", _informant get "id"];
    };
    [_informant] call RW_fnc_kcReport;
}];

// The action is on this man, not on every man. The unit is the JIP id, so it leaves with him.
[_unit] remoteExec ["RW_fnc_kcAction", 0, _unit];

if (_informant get "debug") then {
    diag_log format ["RW Kit Carson '%1': %2 (%3) at grid %4 with %5 line(s).", _id, name _unit, typeOf _unit, _informant get "grid", count _lines];
};

[_informant] call RW_fnc_kcReport;
