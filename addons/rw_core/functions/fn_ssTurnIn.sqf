/*
    Credits every Soil Sample site whose full cans _player is handing in at an Intel Turn-In, completing a site once
    it has the samples it needs, and returns one [objective ID, can class] pair per can claimed, so the turn-in does
    not also count those cans as intel. Cans for a site that is already complete are not claimed and count as intel.
    Server only; called by RW_fnc_itTurnIn before it removes the player's intel.
*/
params [["_player", objNull, [objNull]]];

if (!isServer || {isNull _player} || {isNil "RW_soilSample_cans"}) exitWith { [] };

private _claimed = [];
{
    private _objective = RW_soilSample_cans get _x;
    if (!isNil "_objective") then {
        RW_soilSample_cans deleteAt _x;
        if ((_objective get "status") != (_objective get "completeStatus")) then {
            private _id = _objective get "id";
            private _settings = _objective get "settings";
            (_objective get "progress") params ["_done", "_required"];
            _done = _done + 1;
            _objective set ["progress", [_done, _required]];
            _claimed pushBack [_id, toLower (_settings get "fullClass")];

            if (_done >= _required) then {
                [_objective, groupId group _player] call RW_fnc_objectiveComplete;
                RW_soilSample_objectives deleteAt _id;
                [_id, []] remoteExec ["RW_fnc_ssSite", 0];
                remoteExec ["", format ["RW_soilSample_%1", _id]];
            } else {
                [_objective] call RW_fnc_ssReport;
            };

            if (_settings get "debug") then {
                diag_log format ["RW Soil Sample '%1': can turned in by %2 (%3), %4 of %5.", _id, name _player, groupId group _player, _done, _required];
            };
        };
    };
} forEach ([_player] call RW_fnc_phFilmIds);

_claimed
