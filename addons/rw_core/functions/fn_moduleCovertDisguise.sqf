/*
    Server-side init for the Covert Disguise module. One per mission. The import file's covertDisguise section
    replaces the Eden values entirely, the same way Side Chat works. There is no ID and no result.

    Each client applies the disguise from RW_fnc_initCovertDisguise, because the headgear, the shots and
    setCaptive all belong to the player's own machine. RW_cd_settings is left unset until this publish, so a
    client cannot apply an empty map.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_cd_active", false]) exitWith {
    ["Multiple Covert Disguise modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_cd_active = true;

private _import = ["covertDisguise"] call RW_fnc_getSettings;
private _settings = [[_logic, _import] select (count _import > 0)] call RW_fnc_cdParseSettings;

if ((_settings get "headgear") isEqualTo []) then {
    ["Covert Disguise has no headgear classnames, so nobody can disguise."] call RW_fnc_warn;
};

RW_cd_settings = _settings;
publicVariable "RW_cd_settings";

// publicVariable does not reach a machine that connects later, and the recognition check runs on each of them.
addMissionEventHandler ["PlayerConnected", {
    params ["", "", "", "_jip"];
    if (_jip) then {
        publicVariable "RW_cd_settings";
    };
}];

// The server owns its AI, and each player owns his own knowledge, so every machine runs the check.
["start"] call RW_fnc_cdWatch;
["start"] remoteExec ["RW_fnc_cdWatch", 0, true];

if (_settings get "debug") then {
    diag_log format ["RW Covert Disguise: on. Headgear %1, cooldown %2 s, close check %3 at %4 m.",
        _settings get "headgear", _settings get "cooldown", _settings get "closeCheck", _settings get "closeDistance"];
};

true
