/*
    The Remains watch. Runs every 2 s from fn_moduleRemains.sqf, and from the export build with _force so the
    positions in the export are fresh. Server only.

      - Notes each live player's gear, face and the time (RW_rm_note), for RW_fnc_rmKilled.
      - Reads where each tracked body or bag is (RW_fnc_rmPos). One that is, or whose carrier or vehicle is, inside
        a Home Base's exclusion cylinder is recovered and no longer tracked.
      - One that no longer exists is gone, except a body being bagged (RW_fnc_rmBagged, for up to 10 s) and a
        body ACE deleted within 30 s of its player leaving (fn_moduleRemains.sqf's HandleDisconnect handler),
        which is laid back in its place under the same id (RW_fnc_rmBody).
      - Takes a tracked body out of the garbage collector again, in case a respawn put it back in.

    The result is recorded again when anything changed, or always with _force.
*/
params [["_force", false, [false]]];

if (!isServer || {isNil "RW_rm_tracked"}) exitWith {};

{
    _x setVariable ["RW_rm_note", [time, getUnitLoadout _x, face _x]];
} forEach ((allPlayers - entities "HeadlessClient_F") select { alive _x });

private _changed = _force;
private _recovered = [];
private _gone = [];

{
    private _entry = _x;
    private _obj = _entry get "obj";

    if !(_entry getOrDefault ["missing", false]) then {
        if (isNull _obj) then {
            private _swapAt = _entry getOrDefault ["swap", -1];
            private _baggingAt = _entry getOrDefault ["bagging", -1];
            switch (true) do {
                case (_baggingAt >= 0 && {time - _baggingAt < 10}): {};
                case (_swapAt >= 0 && {time - _swapAt < 30}): {
                    _entry deleteAt "swap";
                    private _body = [_entry] call RW_fnc_rmBody;
                    if (isNull _body) then {
                        _gone pushBack _entry;
                    } else {
                        _entry set ["obj", _body];
                        if (RW_rm_debug) then {
                            diag_log format ["RW Remains: %1's body was deleted when his player left, so it was laid back at %2.",
                                _entry get "id", (_entry get "pos") apply { round _x }];
                        };
                    };
                };
                default { _gone pushBack _entry };
            };
        } else {
            ([_obj, _entry] call RW_fnc_rmPos) params ["_pos", "_dir", "_ok"];
            if (_ok) then {
                _entry set ["pos", _pos];
                _entry set ["dir", _dir];
                private _base = [_pos] call RW_fnc_rmBase;
                if (_base isNotEqualTo "") then { _recovered pushBack [_entry, _base] };
            };
            if (_obj isKindOf "CAManBase" && {isInRemainsCollector _obj}) then { removeFromRemainsCollector [_obj] };
        };
    };
} forEach RW_rm_tracked;

{
    _x params ["_entry", "_base"];
    [_entry, "recovered", _base] call RW_fnc_rmRemove;
    _changed = true;
} forEach _recovered;

{
    [_x, "gone", ""] call RW_fnc_rmRemove;
    _changed = true;
} forEach _gone;

if (_changed) then { [] call RW_fnc_rmReport };
