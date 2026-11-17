/*
    Completes one SR71 Blackbox Recovery objective for each blackbox _player is handing in at an Intel Turn-In, oldest
    first among the sites whose blackbox has been picked up, and returns one [objective ID, blackbox class] pair per
    blackbox claimed, so the turn-in does not also count those as intel. A blackbox with no such site left counts as
    intel. Server only; called by RW_fnc_itTurnIn before it removes the player's intel.
*/
params [["_player", objNull, [objNull]]];

if (!isServer || {isNull _player} || {isNil "RW_sr71_objectives"}) exitWith { [] };

private _claimed = [];
{
    private _class = toLower _x;
    private _index = RW_sr71_objectives findIf { (_x get "boxFound") && {((_x get "settings") get "boxItem") == _class} };
    if (_index != -1) then {
        private _objective = RW_sr71_objectives deleteAt _index;
        [_objective, groupId group _player] call RW_fnc_objectiveComplete;
        _claimed pushBack [_objective get "id", _class];

        if ((_objective get "settings") get "debug") then {
            diag_log format ["RW SR71 Recovery '%1': blackbox turned in by %2 (%3).", _objective get "id", name _player, groupId group _player];
        };
    };
} forEach (magazines _player);

_claimed
