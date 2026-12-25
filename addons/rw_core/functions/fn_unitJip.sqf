/*
    Runs a function about one unit on every machine, now and on each machine that joins later.

    [_unit, "RW_fnc_...", _args] call RW_fnc_unitJip runs [_unit] + _args call RW_fnc_... everywhere.

    The engine keeps one queued call per JIP ID, so everything sent with the unit itself as the ID replaces what was
    queued for him before: a pose used to throw out his name and face, and a talk action his pose. In RW_2 the unit's
    own ID belongs to his animation (switchMove and playMoveNow, dropped with remoteExec ["", _unit]). Anything else
    about him goes through here, which gives each function its own ID: a later call of the same function for the same
    unit replaces the earlier one, and nothing else. RW_fnc_unitJipRun drops the queued calls when he is deleted.
    May be called on any machine.
*/
params [["_unit", objNull, [objNull]], ["_function", "", [""]], ["_args", [], [[]]]];

if (isNull _unit || {_function isEqualTo ""}) exitWith {};

private _netId = netId _unit;
// A string shaped like a netId (number:number) would count as the unit's own ID, so the colon goes.
private _key = format ["%1_%2", _function, (_netId splitString ":") joinString "_"];
[_unit, _netId, _function, _args, _key] remoteExec ["RW_fnc_unitJipRun", 0, _key];
