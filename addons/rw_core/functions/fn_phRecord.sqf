/*
    Starts tracking the film roll _unit's machine just added under its magazine ID _id, and puts on it every photo
    that was waiting for it (RW_fnc_phPhoto). The Intel Turn-In completes the roll's objectives and reports its
    recon photos when the roll is handed in. An empty _id means the film could not be added: the photos are lost
    and their sites can be photographed again. Server only; sent by RW_fnc_phFilm.
*/
params [["_unit", objNull, [objNull]], ["_id", "", [""]]];

if (!isServer || {isNull _unit}) exitWith {};

private _pending = _unit getVariable "RW_photograph_pending";
if (isNil "_pending") exitWith {};
_unit setVariable ["RW_photograph_pending", nil];

if (_id isEqualTo "") exitWith {
    { if ((_x get "film") == "pending") then { _x set ["film", ""] } } forEach (_pending get "objectives");
};

if (isNil "RW_photograph_rolls") then { RW_photograph_rolls = createHashMap };
RW_photograph_rollSerial = (missionNamespace getVariable ["RW_photograph_rollSerial", 0]) + 1;

private _roll = createHashMapFromArray [
    ["id", _id],
    ["serial", RW_photograph_rollSerial],
    ["filmClass", toLower (_pending get "filmClass")],
    ["objectives", []],
    ["photos", []],
    ["seen", createHashMap]
];
RW_photograph_rolls set [_id, _roll];

{ [_roll, _unit, _x] call RW_fnc_phAddToRoll } forEach (_pending get "objectives");
{ [_roll, _unit, createHashMap, _x] call RW_fnc_phAddToRoll } forEach (_pending get "photos");
