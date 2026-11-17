/*
    Finds who an admin wipe is aimed at. _players is the saved-state hashmap keyed by UID. _online is
    [[uid, name], ...] for people connected now, so a name can match someone whose save was never written.
    A UID match wins, because a name can collide with another player's UID. Returns the matching UIDs,
    sorted. More than one means the name was ambiguous.
*/
params [["_players", createHashMap, [createHashMap]], ["_online", [], [[]]], ["_query", "", [""]]];

private _query = _query trim [" ", 0];
if (_query isEqualTo "") exitWith { [] };

private _onlineNames = createHashMap;
{
    if (_x isEqualType [] && {count _x >= 2} && {(_x # 0) isEqualType ""} && {(_x # 1) isEqualType ""}) then {
        private _uid = (_x # 0) trim [" ", 0];
        if (_uid isNotEqualTo "") then { _onlineNames set [_uid, _x # 1] };
    };
} forEach _online;

if (_query in _players || {_query in _onlineNames}) exitWith { [_query] };

private _hits = createHashMap;
{
    if (((_players get _x) getOrDefault ["name", ""]) == _query) then { _hits set [_x, true] };
} forEach keys _players;
{
    if ((_onlineNames get _x) == _query) then { _hits set [_x, true] };
} forEach keys _onlineNames;

private _found = keys _hits;
_found sort true;
_found
