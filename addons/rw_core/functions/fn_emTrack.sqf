/*
    Adds a placed or restored explosive to the tracked list. _owner and _detonator are the last known link, kept
    until a clacker list says otherwise. The magazine falls back to RW_fnc_emMagazine.
    An object already tracked is left as it is. Server only.
*/
params [
    ["_explosive", objNull, [objNull]],
    ["_side", "west", [""]],
    ["_owner", "", [""]],
    ["_detonator", "", [""]],
    ["_magazine", "", [""]],
    ["_trigger", "", [""]]
];

if (!isServer || {isNull _explosive} || {isNil "RW_em_tracked"}) exitWith {};
if (_explosive getVariable ["RW_em", false]) exitWith {};

// Public so the connect action on each player can tell a recorded munition from anything else on the ground.
_explosive setVariable ["RW_em", true, true];

if (_magazine isEqualTo "") then {
    _magazine = [typeOf _explosive] call RW_fnc_emMagazine;
};
if (_side isEqualTo "") then { _side = "west" };

RW_em_tracked pushBack [_explosive, createHashMapFromArray [
    ["side", _side],
    ["owner", _owner],
    ["detonator", _detonator],
    ["magazine", _magazine],
    ["trigger", _trigger]
]];
