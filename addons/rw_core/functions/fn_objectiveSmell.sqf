/*
    Gives each living player of the trigger side who comes within the smell radius of _pos one random smell hint,
    once per site. Players above the trigger height are flying over and don't smell it. Reads smellHints,
    smellRadius, smellMessages, triggerSide and triggerHeight from _settings and does nothing when smellHints is
    off. When _owner has a "completeStatus" (an objective), the hints stop once it reaches that state or fails.
    Server only.
*/
params [["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]], ["_owner", createHashMap, [createHashMap]]];

if (!isServer || {!(_settings get "smellHints")}) exitWith {};

private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));

// Every few seconds is enough: a player on foot covers only a few meters of the radius in that time.
[{
    params ["_args", "_handle"];
    _args params ["_pos", "_radius", "_height", "_side", "_messages", "_owner", "_smelled"];

    if ((_owner getOrDefault ["status", ""]) in [_owner getOrDefault ["completeStatus", "failed"], "failed"]) exitWith {
        [_handle] call CBA_fnc_removePerFrameHandler;
    };

    {
        private _uid = getPlayerUID _x;
        if (alive _x && {(side group _x) isEqualTo _side} && {!(_uid in _smelled)}
            && {(_x distance2D _pos) < _radius} && {((getPosATL _x) select 2) < _height}) then {
            _smelled set [_uid, true];
            [selectRandom _messages] remoteExec ["hintSilent", _x];
        };
    } forEach allPlayers;
}, 2, [_pos, _settings get "smellRadius", _settings get "triggerHeight", _side, _settings get "smellMessages", _owner, createHashMap]] call CBA_fnc_addPerFrameHandler;
