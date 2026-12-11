/*
    Runs on every machine (see RW_fnc_poTraits): sets a player unit's camouflage and audible traits here.
    A trait set only on the player's machine did not reach the server after a respawn (probe playertraits, 2026-12-10),
    and AI detection reads the copy where the AI is local, so each machine sets its own.
*/
params [["_unit", objNull, [objNull]], ["_camo", 1, [0]], ["_audible", 1, [0]]];

if (isNull _unit) exitWith {};
_unit setUnitTrait ["camouflageCoef", _camo];
_unit setUnitTrait ["audibleCoef", _audible];
