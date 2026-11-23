/*
    Plants one east mine at _pos facing _dir and counts it on _owner. A spot within 2 m of a trap already placed
    this mission is skipped and returns objNull. Server only.
*/
params [
    ["_class", "", [""]],
    ["_pos", [0, 0, 0], [[]]],
    ["_dir", 0, [0]],
    ["_owner", createHashMap, [createHashMap]],
    ["_detKey", "detonated", [""]],
    ["_disKey", "disarmed", [""]]
];

if (!isServer) exitWith { objNull };
if (isNil "RW_bt_points") then { RW_bt_points = [] };
if !([_pos, RW_bt_points, 2] call RW_fnc_btFit) exitWith { objNull };

private _mine = createMine [_class, _pos, [], 0];
if (isNull _mine) exitWith { objNull };

_mine setPosATL _pos;
_mine setDir _dir;
_mine setVariable ["RW_bt", [_owner, _detKey, _disKey]];
// Mines take no Killed handler (Arma rejects it as an unknown event), so removal is the only hook. A mine removed
// while a player is defusing it was disarmed. Any other removal is the trap going off: a detonated mine and a trip
// flare both delete themselves.
_mine addEventHandler ["Deleted", {
    params ["_mine"];
    private _kind = ["detonated", "disarmed"] select (_mine getVariable ["RW_bt_defusing", false]);
    [_mine, _kind] call RW_fnc_btCount;
}];

RW_bt_points pushBack _pos;
_mine
