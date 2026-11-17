/*
    Asks every client for its ACRE radio IDs and logs any ID held by two players.
    Server only for the sweep and the tally. A machine with a player answers the one-argument call.

    Duplicate baked IDs are the known cause of a radio that can hear and cannot be heard. The sweep runs
    only while debug is on. Replies from an older sweep are dropped, and the tally waits a fixed moment
    instead of blocking until every client has answered.
*/
if (hasInterface && {!isNull player} && {count _this == 1}) exitWith {
    if (isNil "acre_api_fnc_getCurrentRadioList") exitWith {};
    params [["_scanId", 0, [0]]];
    private _radios = [] call acre_api_fnc_getCurrentRadioList;
    [_scanId, name player, getPlayerUID player, _radios] remoteExec ["RW_fnc_rdScan", 2];
};

if (!isServer) exitWith {};

if (count _this >= 4) exitWith {
    params [["_scanId", -1, [0]], ["_name", "", [""]], ["_uid", "", [""]], ["_radios", [], [[]]]];
    if (_scanId != (missionNamespace getVariable ["RW_rd_scanId", -1])) exitWith {};
    if (_uid isEqualTo "") exitWith {};
    if (isNil "RW_rd_scanResults") then { RW_rd_scanResults = createHashMap };
    RW_rd_scanResults set [_uid, [_name, _radios]];
};

if (count _this != 0) exitWith {};
if (isNil "RW_rd_settings" || {!(RW_rd_settings get "debug")}) exitWith {};
if (isNil "acre_api_fnc_getCurrentRadioList") exitWith {};

private _humans = allPlayers select { !(_x in entities "HeadlessClient_F") };
if (_humans isEqualTo []) exitWith {};

RW_rd_scanId = (missionNamespace getVariable ["RW_rd_scanId", 0]) + 1;
RW_rd_scanResults = createHashMap;
private _scanId = RW_rd_scanId;

[_scanId] remoteExec ["RW_fnc_rdScan", 0];

[{
    params ["_scanId"];
    if (_scanId != (missionNamespace getVariable ["RW_rd_scanId", -1])) exitWith {};
    if (isNil "RW_rd_scanResults") exitWith {};

    private _byRadio = createHashMap;
    {
        _y params ["_name", "_radios"];
        {
            private _holders = _byRadio getOrDefault [_x, []];
            _holders pushBack _name;
            _byRadio set [_x, _holders];
        } forEach _radios;
    } forEach RW_rd_scanResults;

    private _duplicates = 0;
    {
        if (count _y > 1) then {
            _duplicates = _duplicates + 1;
            diag_log format ["RW Radio: radio ID '%1' is carried by %2. Two units sharing one ACRE ID cannot be heard.", _x, _y];
        };
    } forEach _byRadio;

    if (_duplicates == 0) then {
        diag_log format ["RW Radio: radio ID scan found no duplicates across %1 player(s).", count RW_rd_scanResults];
    };
    RW_rd_scanResults = nil;
}, [_scanId], 8] call CBA_fnc_waitAndExecute;
