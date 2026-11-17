/*
    Puts a player back where they were and gives them their gear. Runs on the machine that owns the unit,
    because setUnitLoadout only affects a local unit. _move is false when no saved or Home Base position
    was usable, and the mission start is then left alone.
*/
params [
    ["_unit", objNull, [objNull]],
    ["_pos", [], [[]]],
    ["_dir", 0, [0]],
    ["_loadout", [], [[]]],
    ["_move", false, [true]]
];

if (!local _unit || {!alive _unit}) exitWith {};

if (vehicle _unit != _unit) then { moveOut _unit };
if (_move && {count _pos == 3}) then {
    _unit setPosASL _pos;
    _unit setDir _dir;
};
if (_loadout isEqualType [] && {count _loadout >= 10}) then {
    // Copy so applying it cannot change the record the next export writes.
    _unit setUnitLoadout +_loadout;
};
