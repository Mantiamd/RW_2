/*
    Enables crew requests on one module's vehicles and publishes the ACE menu. Server only.
    Deviation: there is no acSpawn and no acReport. AI Crew is a facility on vehicles that already exist, not a
    spawned objective, and it does not write a campaign result. The ID is still claimed so it cannot collide
    with one that does.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};
if !([_id, "AI Crew"] call RW_fnc_claimId) exitWith {};

private _vehicles = [];
{
    if (_x getVariable ["RW_ac_enabled", false]) then {
        [format ["AI Crew '%1' left a %2 alone because another module already manages it.", _id, typeOf _x]] call RW_fnc_warn;
    } else {
        if (netId _x isEqualTo "") then {
            [format ["AI Crew '%1' left a %2 alone because it has no network id.", _id, typeOf _x]] call RW_fnc_warn;
        } else {
            _vehicles pushBack _x;
        };
    };
} forEach (_settings get "vehicles");
if (_vehicles isEqualTo []) exitWith {};

_settings set ["vehicles", _vehicles];

if (isNil "RW_ac_modules") then { RW_ac_modules = createHashMap };
RW_ac_modules set [_id, createHashMapFromArray [
    ["settings", _settings],
    ["vehicles", _vehicles],
    ["assigned", []]
]];

if (isNil "RW_ac_entries") then { RW_ac_entries = [] };

{
    private _vehicle = _x;
    _vehicle setVariable ["RW_ac_enabled", true, true];
    _vehicle setVariable ["RW_ac_id", _id, true];
    _vehicle setVariable ["RW_ac_hasCrew", false, true];
    _vehicle setVariable ["RW_ac_requireEngineOff", _settings get "requireEngineOff", true];
    _vehicle setVariable ["RW_ac_settings", _settings];
    _vehicle setVariable ["RW_ac_debug", _settings get "debug", true];
    _vehicle setVariable ["RW_ac_crew", [], true];
    _vehicle setVariable ["RW_ac_group", grpNull, true];
    _vehicle setVariable ["RW_ac_locked", []];

    // Killed only fires where the vehicle is local, which is the pilot's machine while it is being flown, and this
    // runs on the server. MPKilled fires on every machine.
    _vehicle addMPEventHandler ["MPKilled", {
        if (!isServer) exitWith {};
        params ["_vehicle"];
        [_vehicle, true] call RW_fnc_acDismiss;
    }];
    _vehicle addEventHandler ["Local", {
        params ["_vehicle"];
        [_vehicle] call RW_fnc_acFollow;
    }];

    RW_ac_entries pushBackUnique (netId _vehicle);
} forEach _vehicles;

[RW_fnc_acMonitor, _settings get "monitorInterval", [_id]] call CBA_fnc_addPerFrameHandler;
[+ RW_ac_entries] remoteExec ["RW_fnc_acSync", 0, "RW_ac"];

if (_settings get "debug") then {
    diag_log format ["RW AI Crew '%1': %2 vehicles at grid %3.", _id, count _vehicles, [_pos] call RW_fnc_posToGrid];
};
