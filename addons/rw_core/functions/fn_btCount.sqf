/*
    Counts one trap as detonated or disarmed and reports the owner. The first call wins, so a trap reported by an
    event and then deleted is not counted twice. A trap that is still in the world is deleted, so a punji cannot go off
    again and a disarmed mine is not left armed. Server only; a client call is forwarded here.
*/
params [["_mine", objNull, [objNull]], ["_kind", "detonated", [""]]];

if (!isServer) exitWith { _this remoteExec ["RW_fnc_btCount", 2] };
if (isNull _mine) exitWith {};
if (_mine getVariable ["RW_bt_done", false]) exitWith {};

private _link = _mine getVariable "RW_bt";
if (isNil "_link") exitWith {};

_mine setVariable ["RW_bt_done", true];
_link params ["_owner", "_detKey", "_disKey"];
private _key = [_detKey, _disKey] select (_kind == "disarmed");
_owner set [_key, (_owner get _key) + 1];
[_owner] call (_owner get "report");

if (alive _mine) then { deleteVehicle _mine };
