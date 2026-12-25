/*
    Deletes what a system spawned, except prisoners. A man handcuffed by ACE belongs to the players who took him, so
    he stays in the world, and so does a vehicle he is sitting in (it may be a boat on open water). He is moved to a
    group of his own, so his old group can go and no longer holds a spawn slot. Server only.

    _reason   the word for RW_fnc_tagGone, or "" to log none
    _vehicles deleted with their crews
    _men      men to delete, or groups to delete with all their men; players are never deleted
    _groups   groups to delete once they are empty; men still in them stay

    Returns the prisoners and vehicles that were kept. The caller checks first that no player is near.
*/
params [["_reason", "", [""]], ["_vehicles", [], [[]]], ["_men", [], [[]]], ["_groups", [], [[]]]];

if (!isServer) exitWith { [] };

_vehicles = _vehicles select { !isNull _x };
_groups = +_groups;
private _units = [];
{
    if (_x isEqualType grpNull) then {
        _units append (units _x);
        _groups pushBack _x;
    } else {
        if (!isNull _x) then { _units pushBack _x };
    };
} forEach _men;
{ _units append (crew _x) } forEach _vehicles;

private _kept = [];
{
    if (alive _x && {_x getVariable ["ace_captives_isHandcuffed", false]}) then {
        _kept pushBackUnique _x;
        if (!isNull objectParent _x) then { _kept pushBackUnique objectParent _x };
        if (!isPlayer _x) then { [_x] joinSilent (createGroup [side group _x, true]) };
    };
} forEach (_units arrayIntersect _units);

_units = (_units - _kept) select { !isPlayer _x };
if (_reason isNotEqualTo "") then { [_reason, (_vehicles - _kept) + _units] call RW_fnc_tagGone };

{
    private _vehicle = _x;
    // Boats put anyone who gets out back in until one of these is set. A kept boat needs it too, so the prisoner can
    // be taken out.
    _vehicle setVariable ["RW_boatRoute_deleting", true];
    _vehicle setVariable ["RW_waterway_deleting", true];
    { _vehicle deleteVehicleCrew _x } forEach (((crew _vehicle) - _kept) select { !isPlayer _x });
    if !(_vehicle in _kept) then { deleteVehicle _vehicle };
} forEach _vehicles;
{ deleteVehicle _x } forEach _units;
{ if (!isNull _x) then { deleteGroup _x } } forEach _groups;

_kept
