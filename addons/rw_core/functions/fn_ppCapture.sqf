/*
    Refreshes every connected living player, and drops anyone connected but dead, then reports.
    Called from #rwexport so the result is the end of the session rather than the last disconnect.
    Someone who is not connected keeps the record they already have.
*/
if (!isServer || {isNil "RW_pp_players"}) exitWith {};

{
    if !(_x isKindOf "HeadlessClient_F") then {
        private _uid = getPlayerUID _x;
        if (_uid isNotEqualTo "") then {
            if (alive _x) then {
                // An imported record stays untouched until it has been applied. Overwriting it now would save the
                // spawn point, and a snapshot of someone already here must not be applied again on respawn.
                if (RW_pp_consumed getOrDefault [_uid, false] || {!(_uid in RW_pp_players)}) then {
                    if ([_x] call RW_fnc_ppStore) then {
                        RW_pp_consumed set [_uid, true];
                    };
                };
            } else {
                RW_pp_players deleteAt _uid;
            };
        };
    };
} forEach allPlayers;

[] call RW_fnc_ppReport;
