/*
    Lays a dead man back in the field for the Remains system: a unit of the entry's unitClass, with its loadout
    and face, at its pos and dir, killed so he lies dead. Used to put back an imported body (RW_fnc_rmRestore) and
    to replace a body ACE deleted when its player left (RW_fnc_rmTick). Returns the body, or objNull when the
    class isn't loaded. Server only.

    He is made in a group of his own on the west side, away from every player group; it is deleted when empty.
    Creating, tagging, gearing and killing run unscheduled in one go, so no live man is ever seen. He was never a
    player, so RW_fnc_rmKilled leaves him alone, and Civilian Activity doesn't take his death for a fight. He has
    no RW_from tag, so no system counts him as a loss. Like any man who dies, he drops the weapon in his hands
    beside him; the row keeps the loadout it came with, so the next export reports the same one. Face, like name, only takes on the machine that sets it,
    so it is sent to every machine, players who join later included. Any ACE action works on him as on any body.
*/
params [["_entry", createHashMap, [createHashMap]]];

if (!isServer) exitWith { objNull };

private _class = _entry get "unitClass";
if (!isClass (configFile >> "CfgVehicles" >> _class) || {!(_class isKindOf "CAManBase")}) exitWith { objNull };

private _unit = objNull;
isNil {
    private _group = createGroup [west, true];
    if (isNull _group) exitWith {};
    _unit = _group createUnit [_class, _entry get "pos", [], 0, "CAN_COLLIDE"];
    if (isNull _unit) exitWith {};
    _unit setVariable ["RW_rm_id", _entry get "id", true];
    _unit disableAI "ALL";
    private _loadout = _entry get "loadout";
    if (_loadout isEqualType [] && {count _loadout >= 10}) then { _unit setUnitLoadout +_loadout };
    _unit setDir (_entry get "dir");
    _unit setPosATL (_entry get "pos");
    _unit setDamage 1;
};

if (isNull _unit) exitWith { objNull };

removeFromRemainsCollector [_unit];

private _face = _entry get "face";
if (_face isNotEqualTo "") then {
    [_unit, "", _face, ""] remoteExec ["RW_fnc_objectiveIdentity", 0, _unit];
};

_unit
