/*
    Server-side init for the Radio module.

    One module for the mission. Team radios drain a battery and can send a reaction patrol once a group has
    talked long enough. Survival radios have no battery: one long call sends hunters after that player.
    Players get no map marker. Each client starts its ACRE listeners from RW_fnc_initRadio.

    This follows Smarter AA rather than the instruction file set. The import "radio" section replaces Eden,
    and the result uses the fixed ID "radio". There is no spawn scheduler, because a transmission is the
    event. The client init is postInit because those listeners have to run on each player.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_rd_active", false]) exitWith {
    ["Multiple Radio modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_rd_active = true;

// ACRE is not a required addon. The rest of the mod still loads when a server does not use radios.
if (isNil "acre_api_fnc_getCurrentRadioList") exitWith {
    ["Radio needs ACRE, so it is off."] call RW_fnc_warn;
    true
};

private _import = ["radio"] call RW_fnc_getSettings;
private _settings = [[_logic, _import] select (count _import > 0)] call RW_fnc_rdParseSettings;
if (isNil "_settings") exitWith { true };

if !(["radio", "Radio"] call RW_fnc_claimId) exitWith { true };

RW_rd_settings = _settings;
publicVariable "RW_rd_settings";

// Same map the parser stored, so a restored level and a level drained this session are one table.
RW_rd_batteries = _settings get "batteries";
publicVariable "RW_rd_batteries";

RW_rd_starts = createHashMap;
RW_rd_groupTime = createHashMap;
RW_rd_patrols = [];
RW_rd_hunters = [];
RW_rd_huntsPending = 0;
RW_rd_tracked = createHashMap;
RW_rd_footprints = [];
RW_rd_cooldowns = createHashMap;

RW_rd_result = createHashMapFromArray [
    ["id", "radio"],
    ["patrols", 0],
    ["hunts", 0],
    ["batteriesReplaced", 0],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []]
];
[] call RW_fnc_rdReport;

// publicVariable does not reach a machine that connects later.
addMissionEventHandler ["PlayerConnected", {
    params ["", "", "", "_jip"];
    if (_jip) then {
        publicVariable "RW_rd_settings";
        publicVariable "RW_rd_batteries";
    };
}];

[] spawn RW_fnc_rdTrail;

if (_settings get "debug") then {
    [{ [] call RW_fnc_rdScan }, 60] call CBA_fnc_addPerFrameHandler;
    diag_log format ["RW Radio: on. Team radios %1, survival radios %2, battery %3, patrols %4.",
        _settings get "teamRadios", _settings get "survivalRadios", _settings get "enableBattery", _settings get "enablePatrol"];
};

true
