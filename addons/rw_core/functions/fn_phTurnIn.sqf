/*
    Claims every tracked film roll _player is handing in at an Intel Turn-In: completes the Photograph objectives
    on it and collects its recon photos. Returns one [objective IDs, film class, recon photos] entry per roll, so
    the turn-in does not also count those rolls as intel. Server only; called by RW_fnc_itTurnIn before it removes
    the player's intel.
*/
params [["_player", objNull, [objNull]]];

if (!isServer || {isNull _player} || {isNil "RW_photograph_rolls"}) exitWith { [] };

private _claimed = [];
{
    private _roll = RW_photograph_rolls get _x;
    if (!isNil "_roll") then {
        RW_photograph_rolls deleteAt _x;
        private _ids = [];
        {
            [_x, groupId group _player] call RW_fnc_objectiveComplete;
            _ids pushBack (_x get "id");
            if ((_x get "settings") get "debug") then {
                diag_log format ["RW Photograph '%1': film turned in by %2 (%3).", _x get "id", name _player, groupId group _player];
            };
        } forEach (_roll get "objectives");
        _claimed pushBack [_ids, _roll get "filmClass", _roll get "photos"];
    };
} forEach ([_player] call RW_fnc_phFilmIds);

_claimed
