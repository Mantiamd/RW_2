/*
    Server: starts one catalog entry's RW system by sending its instruction to the same handler rw_import.txt uses.
    _pos, when given, moves the instruction's grid there (map click). A repeat spawn of the same entry gets the
    ID suffix _2, _3 and so on, because RW_fnc_claimId refuses an ID that is already in use.
    Reports the RW warnings raised in the 3 seconds after the handler ran, to the requester and the RPT.
    Returns nothing; run through remoteExec (scheduled) or spawn, because it waits.
*/
params [["_key", "", [""]], ["_pos", [], [[]]], ["_ownerArg", 0, [0]]];

if (!isServer) exitWith {};
private _owner = [_ownerArg, remoteExecutedOwner] select isRemoteExecuted;
if !([_owner] call RWT_fnc_allowed) exitWith {};

// The warning count below needs a pause, and handlers expect the scheduled environment Campaign Core gives them.
if (!canSuspend) exitWith { [_key, _pos, _owner] spawn RWT_fnc_spawn; };

private _fnc_tell = {
    params ["_text"];
    diag_log format ["RWT %1", _text];
    if (_owner == 0) then {
        if (hasInterface) then { systemChat format ["RW Test: %1", _text] };
    } else {
        [format ["RW Test: %1", _text]] remoteExec ["systemChat", _owner];
    };
};

private _entry = [_key] call RWT_fnc_entry;
if (isNil "_entry") exitWith { [format ["FAIL spawn: no catalog entry '%1'.", _key]] call _fnc_tell; };

private _instruction = [+(_entry getOrDefault ["instruction", []])] call RW_fnc_pairsToHashMap;
if (isNil "_instruction" || {count _instruction == 0}) exitWith {
    [format ["'%1' is placed in mission.sqm and has nothing to spawn.", _entry get "title"]] call _fnc_tell;
};

private _type = _instruction getOrDefault ["type", ""];
private _handler = (missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap]) get _type;
if (isNil "_handler") exitWith {
    [format ["FAIL spawn %1: no handler is registered for instruction type '%2'.", _key, _type]] call _fnc_tell;
};

if (isNil "RWT_spawnCounts") then { RWT_spawnCounts = createHashMap };
private _count = (RWT_spawnCounts getOrDefault [_key, 0]) + 1;
RWT_spawnCounts set [_key, _count];

// The catalog turns debug on for every system. The Tools toggle sets RW_debug_all false to turn it off for new spawns,
// and RW_fnc_readSettings can only force debug on, so the instruction's own value is overridden here.
if !(missionNamespace getVariable ["RW_debug_all", true]) then { _instruction set ["debug", false] };

private _id = _instruction get "id";
if (_count > 1) then { _id = format ["%1_%2", _id, _count] };
_instruction set ["id", _id];

private _anchor = if (_pos isEqualTo []) then { [_entry] call RWT_fnc_sitePos } else {
    _instruction set ["grid", [_pos] call RW_fnc_posToGrid];
    [_pos select 0, _pos select 1, 0]
};

// Props get a suffix from one counter for the whole session, so names never collide across entries.
RWT_propCounter = (missionNamespace getVariable ["RWT_propCounter", 0]) + 1;
private _names = [_entry, _anchor, str RWT_propCounter] call RWT_fnc_props;
if (count _names > 0) then {
    { _instruction set [_x, [_y, _names] call RWT_fnc_replaceNames] } forEach +_instruction;
};

private _warningsBefore = count (missionNamespace getVariable ["RW_core_warnings", []]);

[_instruction] call _handler;

if (isNil "RWT_lastIds") then { RWT_lastIds = createHashMap };
RWT_lastIds set [_key, _id];

sleep 3;

private _new = (missionNamespace getVariable ["RW_core_warnings", []]) select [_warningsBefore];
// RW warnings name their instance in quotes ("Mobile Mortar 'mobileMortar_1_1' ..."). One that names another
// instance came from a system already running, so it isn't this spawn's.
private _messages = (_new apply { _x select 1 }) select {
    (_x find ("'" + _id + "'")) != -1 || {(_x regexFind ["'[A-Za-z0-9_]+'"]) isEqualTo []}
};

if (isNil "RWT_runs") then { RWT_runs = [] };
RWT_runs pushBack [_key, _id, _messages];

private _grid = _instruction getOrDefault ["grid", "-"];
if (_messages isEqualTo []) then {
    [format ["PASS spawn %1 as '%2' at grid %3, no warnings.", _entry get "title", _id, _grid]] call _fnc_tell;
} else {
    [format ["WARN spawn %1 as '%2' at grid %3, %4 warning(s) in chat and RPT.", _entry get "title", _id, _grid, count _messages]] call _fnc_tell;
};
