/*
    Gives each living player of the trigger side who comes within the smell radius of _pos one random smell hint,
    once per site. Players above the trigger height are flying over and don't smell it. Reads smellHints,
    smellRadius, smellMessages, triggerSide and triggerHeight from _settings and does nothing when smellHints is
    off. When _owner has a "completeStatus" (an objective), the hints stop once it reaches that state or fails. With a
    _group (a Camp's sentries, as a camp has no such state), they stop once none of its men is left.
    Server only.
*/
params [["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]], ["_owner", createHashMap, [createHashMap]], ["_group", grpNull, [grpNull]]];

if (!isServer || {!(_settings get "smellHints")}) exitWith {};

private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));

// Every few seconds is enough: a player on foot covers only a few meters of the radius in that time.
[{
    params ["_args", "_handle"];
    _args params ["_pos", "_radius", "_height", "_side", "_messages", "_owner", "_smelled", "_group", "_hasGroup"];

    if ((_owner getOrDefault ["status", ""]) in [_owner getOrDefault ["completeStatus", "failed"], "failed"]
        || {_hasGroup && {!([_group] call RW_fnc_groupActive)}}) exitWith {
        [_handle] call CBA_fnc_removePerFrameHandler;
    };

    {
        private _uid = getPlayerUID _x;
        if (alive _x && {(side group _x) isEqualTo _side} && {!(_uid in _smelled)}
            && {(_x distance2D _pos) < _radius} && {((ASLToAGL getPosASL _x) select 2) < _height}) then {
            _smelled set [_uid, true];
            [selectRandom _messages] remoteExec ["hintSilent", _x];
        };
    } forEach allPlayers;
}, 2, [_pos, _settings get "smellRadius", _settings get "triggerHeight", _side, _settings get "smellMessages", _owner, createHashMap, _group, !isNull _group]] call CBA_fnc_addPerFrameHandler;
