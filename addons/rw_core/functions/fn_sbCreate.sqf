/*
    Enables STABO on one module's helicopters and publishes the ACE menu. Server only.
    Deviation: there is no sbSpawn and no sbReport. STABO is a facility on helicopters that already exist, not a
    spawned objective, and it does not write a campaign result. The ID is still claimed so it cannot collide
    with one that does.

    Each helicopter stores its own phase. Two helicopters on one module do not share a rope, and a second module
    does not replace the first module's settings.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};
if !([_id, "STABO"] call RW_fnc_claimId) exitWith {};

private _vehicles = [];
{
    if (_x getVariable ["RW_sb_enabled", false]) then {
        [format ["STABO '%1' left a %2 alone because another module already manages it.", _id, typeOf _x]] call RW_fnc_warn;
    } else {
        if (netId _x isEqualTo "") then {
            [format ["STABO '%1' left a %2 alone because it has no network id.", _id, typeOf _x]] call RW_fnc_warn;
        } else {
            _vehicles pushBack _x;
        };
    };
} forEach (_settings get "vehicles");
if (_vehicles isEqualTo []) exitWith {};

_settings set ["vehicles", _vehicles];

if (isNil "RW_sb_helis") then { RW_sb_helis = [] };

{
    private _heli = _x;
    _heli setVariable ["RW_sb_enabled", true, true];
    _heli setVariable ["RW_sb_id", _id, true];
    _heli setVariable ["RW_sb_phase", "idle", true];
    _heli setVariable ["RW_sb_minHeight", _settings get "minHeight", true];
    _heli setVariable ["RW_sb_maxHeight", _settings get "maxHeight", true];
    _heli setVariable ["RW_sb_releaseHeight", _settings get "releaseHeight", true];
    _heli setVariable ["RW_sb_groundRadius", _settings get "groundRadius", true];
    _heli setVariable ["RW_sb_groundMin", _settings get "groundMinHeight", true];
    _heli setVariable ["RW_sb_groundMax", _settings get "groundMaxHeight", true];
    _heli setVariable ["RW_sb_attachDistance", _settings get "attachDistance", true];
    _heli setVariable ["RW_sb_maxAttachments", _settings get "maxAttachments", true];
    _heli setVariable ["RW_sb_searchRadius", _settings get "searchRadius", true];
    _heli setVariable ["RW_sb_attached", [], true];
    _heli setVariable ["RW_sb_settings", _settings];
    _heli setVariable ["RW_sb_debug", _settings get "debug"];
    _heli setVariable ["RW_sb_load", []];
    _heli setVariable ["RW_sb_riders", []];
    _heli setVariable ["RW_sb_stowed", []];
    _heli setVariable ["RW_sb_token", 0];

    // Killed and Deleted run where the helicopter is local, which is the pilot's machine while it is being flown.
    _heli addEventHandler ["Killed", {
        params ["_heli"];
        [_heli, true] remoteExec ["RW_fnc_sbRelease", 2];
    }];
    _heli addEventHandler ["Deleted", {
        params ["_heli"];
        [_heli, true] remoteExec ["RW_fnc_sbRelease", 2];
    }];

    RW_sb_helis pushBackUnique (netId _heli);
} forEach _vehicles;

[+ RW_sb_helis] remoteExec ["RW_fnc_sbSync", 0, "RW_sb"];

if (_settings get "debug") then {
    diag_log format ["RW STABO '%1': %2 helicopters at grid %3.", _id, count _vehicles, [_pos] call RW_fnc_posToGrid];
};
