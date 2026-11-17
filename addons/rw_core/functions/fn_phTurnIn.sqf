/*
    Completes every Photograph objective whose film roll _player is handing in at an Intel Turn-In, and returns one
    [objective ID, film class] pair per roll claimed, so the turn-in does not also count those rolls as intel.
    Server only; called by RW_fnc_itTurnIn before it removes the player's intel.
*/
params [["_player", objNull, [objNull]]];

if (!isServer || {isNull _player} || {isNil "RW_photograph_films"}) exitWith { [] };

private _claimed = [];
{
    private _objective = RW_photograph_films get _x;
    if (!isNil "_objective") then {
        RW_photograph_films deleteAt _x;
        [_objective, groupId group _player] call RW_fnc_objectiveComplete;
        _claimed pushBack [_objective get "id", toLower ((_objective get "settings") get "filmClass")];

        if ((_objective get "settings") get "debug") then {
            diag_log format ["RW Photograph '%1': film turned in by %2 (%3).", _objective get "id", name _player, groupId group _player];
        };
    };
} forEach ([_player] call RW_fnc_phFilmIds);

_claimed
