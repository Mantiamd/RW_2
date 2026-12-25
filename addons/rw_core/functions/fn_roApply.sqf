/*
    Puts a player at their RON spot and gives them their saved gear. Runs on the machine that owns the unit, because
    setUnitLoadout only affects a local unit. An empty _pos leaves the unit where it is and still gives the gear.
*/
params [
    ["_unit", objNull, [objNull]],
    ["_pos", [], [[]]],
    ["_dir", 0, [0]],
    ["_loadout", [], [[]]]
];

if (!local _unit || {!alive _unit}) exitWith {};

if (!isNull objectParent _unit) then { moveOut _unit };
if (count _pos == 3) then {
    _unit setPosASL _pos;
    _unit setDir _dir;
};
if (count _loadout >= 10) then {
    _unit setUnitLoadout +_loadout;
};

// The saved gear may bring back a clacker. Emplaced Munitions only tries for two minutes after spawn, so ask again.
if ((entities "RW_Core_EmplacedMunitions") isNotEqualTo []) then {
    [_unit] remoteExec ["RW_fnc_emRequest", 2];
};
