/*
    Builds one Mobile Mortar objective's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Returns nil, after warning, when the mortar is not a static
    weapon, the target grid is not on this map, or none of the crew classnames are infantry.

    No garrison settings: the three-man crew is the whole objective. The spawn scheduler is fixed to one timer
    spawn, because the crew exists from mission start rather than waiting for a trigger.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Mobile Mortar '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    // Import only: the previous cycle's outcome, in the same values the export writes.
    ["status", "Status", "pending", ["pending", "spawned", "engaged", "eliminated"]],
    ["crewSide", "CrewSide", "east", _sides],
    ["crewClassnames", "CrewClassnames", [
        "O_hssn_nlf68_mortarcrew_tripod", "O_hssn_nlf68_mortarcrew_barrel", "O_hssn_nlf68_mortarcrew_ammo"
    ]],
    ["mortarClass", "MortarClass", "vn_o_nva_static_mortar_type53"],
    ["targetGrid", "TargetGrid", ""],
    ["targetSpread", "TargetSpread", 50],
    ["salvoSize", "SalvoSize", 3],
    ["setupTime", "SetupTime", 30],
    ["packTime", "PackTime", 30],
    ["moveMin", "MoveMin", 200],
    ["moveMax", "MoveMax", 800],
    ["hopMin", "HopMin", 150],
    ["resumeTime", "ResumeTime", 120],
    ["engageRadius", "EngageRadius", 150],
    ["spawnDelay", "SpawnDelay", 0],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["detectionThreshold", "DetectionThreshold", 1.5],
    ["detectAi", "DetectAI", false]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);

// Only eliminated carries over. A crew that was still alive last cycle starts again.
if ((_settings get "status") != "eliminated") then { _settings set ["status", "pending"] };

_settings set ["targetSpread", (_settings get "targetSpread") max 0];
_settings set ["salvoSize", (round (_settings get "salvoSize")) max 1];
_settings set ["setupTime", (_settings get "setupTime") max 0];
_settings set ["packTime", (_settings get "packTime") max 0];
private _moveMin = (_settings get "moveMin") max 50;
private _moveMax = (_settings get "moveMax") max _moveMin;
_settings set ["moveMin", _moveMin];
_settings set ["moveMax", _moveMax];
// Two points in the ring can be at most a diameter apart. A larger hop can never be satisfied.
private _hop = (_settings get "hopMin") max 0;
private _hopLimit = _moveMax * 2;
if (_hop > _hopLimit) then {
    [format ["%1 hop of %2 m is farther than the move ring allows, so it is reduced to %3 m.", _label, _hop, _hopLimit]] call RW_fnc_warn;
    _hop = _hopLimit;
};
_settings set ["hopMin", _hop];
_settings set ["resumeTime", (_settings get "resumeTime") max 0];
_settings set ["engageRadius", (_settings get "engageRadius") max 25];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];
_settings set ["detectionThreshold", (_settings get "detectionThreshold") max 0];

// One crew, from mission start. The scheduler still needs these keys.
_settings set ["spawnMode", "timer"];
_settings set ["repeat", false];
_settings set ["repeatInterval", 0];
_settings set ["maxActive", 1];

private _mortarClass = _settings get "mortarClass";
if !(isClass (configFile >> "CfgVehicles" >> _mortarClass) && {_mortarClass isKindOf "StaticWeapon"}) exitWith {
    [format ["%1 mortar class '%2' is not a static weapon, so it was skipped.", _label, _mortarClass]] call RW_fnc_warn;
    nil
};

private _targetPos = [_settings get "targetGrid"] call RW_fnc_gridToPos;
if (_targetPos isEqualTo []) exitWith {
    [format ["%1 target grid '%2' is not a valid 8-digit grid on this map, so it was skipped.", _label, _settings get "targetGrid"]] call RW_fnc_warn;
    nil
};
_settings set ["targetPos", _targetPos];

private _classes = (_settings get "crewClassnames") select {
    private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
    if (!_valid) then {
        [format ["%1 crew class '%2' is not an infantry class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
};
if (_classes isEqualTo []) exitWith {
    [format ["%1 has no valid crew classnames, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};
if (count _classes > 3) then {
    [format ["%1 has %2 crew classnames, so the first three are used.", _label, count _classes]] call RW_fnc_warn;
    _classes = _classes select [0, 3];
};
// One or two classnames still make a three-man crew.
while {count _classes < 3} do {
    _classes pushBack (_classes select 0);
};
_settings set ["crewClassnames", _classes];

_settings
