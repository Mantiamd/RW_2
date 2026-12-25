/*
    Server: fills the free armed turrets of a vehicle, including door guns that are person turrets. Seats with no
    weapon are skipped so a copilot is not given a gunner. The crew cannot be damaged. Unarmed cargo is left open.
*/
if (!isServer) exitWith {};

params [["_vehicle", objNull, [objNull]], ["_unit", objNull, [objNull]]];

if (isNull _vehicle || {isNull _unit} || {!alive _unit} || {!isPlayer _unit}) exitWith {};

private _callerOwner = remoteExecutedOwner;
private _localCall = _callerOwner in [0, clientOwner];
private _ownsUnit = if (_localCall) then { local _unit } else { owner _unit == _callerOwner };
if (!_ownsUnit || {_unit != driver _vehicle}) exitWith {};

private _fnc_tell = {
    params ["_text"];
    if (_localCall) then {
        systemChat _text;
    } else {
        if (_callerOwner > 0) then { [_text] remoteExec ["systemChat", _callerOwner] };
    };
};

if !(_vehicle getVariable ["RW_ac_enabled", false]) exitWith {};
if (_vehicle getVariable ["RW_ac_hasCrew", false]) exitWith { ["This vehicle already has crew."] call _fnc_tell };
if (_vehicle getVariable ["RW_ac_processing", false]) exitWith { ["Crew is already being assigned."] call _fnc_tell };

private _settings = _vehicle getVariable ["RW_ac_settings", createHashMap];
if (_settings getOrDefault ["requireEngineOff", true] && {isEngineOn _vehicle}) exitWith {
    ["Shut the engine down before requesting crew."] call _fnc_tell
};

private _max = _settings getOrDefault ["maxCrew", 0];
private _paths = [];
{
    if (_max > 0 && {count _paths >= _max}) exitWith {};
    // Unarmed turrets are copilots and passenger seats. Armed person turrets are door guns.
    if (isNull (_vehicle turretUnit _x) && {(_vehicle weaponsTurret _x) isNotEqualTo []}) then {
        _paths pushBack _x;
    };
} forEach allTurrets [_vehicle, true];

if (_paths isEqualTo []) exitWith { ["No gun positions are free."] call _fnc_tell };

private _sideName = _settings getOrDefault ["crewSide", "driver"];
private _side = switch (_sideName) do {
    case "east": { east };
    case "west": { west };
    case "independent": { independent };
    case "civilian": { civilian };
    default { side group _unit };
};
private _classes = _settings getOrDefault ["gunnerClassnames", []];
if (_classes isEqualTo []) exitWith { ["No gunner classnames are configured."] call _fnc_tell };

_vehicle setVariable ["RW_ac_processing", true];
private _group = createGroup [_side, true];
_group setBehaviour "COMBAT";
_group setCombatMode "RED";
_group allowFleeing 0;
private _pending = [];

{
    private _path = _x;
    _vehicle lockTurret [_path, false];
    private _class = selectRandom _classes;
    private _gunner = _group createUnit [_class, getPosATL _vehicle, [], 0, "NONE"];
    if (isNull _gunner) then {
        if (_settings getOrDefault ["debug", false]) then {
            diag_log format ["RW AI Crew '%1': %2 failed to spawn.", _vehicle getVariable ["RW_ac_id", ""], _class];
        };
    } else {
        // Before the seat check, so a failed move-in cannot kill them, and before AI Tweaks' next-frame init.
        _gunner allowDamage false;
        _gunner setVariable ["RW_ac_crew", true, true];
        _gunner setVariable ["RW_aiTweaks_applied", true, true];
        _gunner moveInTurret [_vehicle, _path];
        _pending pushBack [_gunner, _path];
    };
} forEach _paths;

// Logged for replay checks, but not tagged with RW_fnc_tagFrom: they crew a player's vehicle, so the air result
// must not count them.
[_vehicle getVariable ["RW_ac_id", ""], _pending apply { _x select 0 }] call RW_fnc_tagLog;

if (_pending isEqualTo []) exitWith {
    deleteGroup _group;
    _vehicle setVariable ["RW_ac_processing", false];
    ["No gun positions are free."] call _fnc_tell
};

private _fnc_assign = {
    params ["_vehicle", "_group", "_pending", "_settings", "_localCall", "_callerOwner"];

    private _fnc_tell = {
        params ["_text"];
        if (_localCall) then {
            systemChat _text;
        } else {
            if (_callerOwner > 0) then { [_text] remoteExec ["systemChat", _callerOwner] };
        };
    };
    private _fnc_drop = {
        {
            _x params ["_gunner"];
            if (!isNull _gunner) then { deleteVehicle _gunner };
        } forEach _pending;
        if (!isNull _group) then { deleteGroup _group };
        if (!isNull _vehicle) then { _vehicle setVariable ["RW_ac_processing", false] };
    };

    if (isNull _vehicle || {!alive _vehicle}) exitWith { call _fnc_drop };

    private _crew = [];
    private _locked = [];
    {
        _x params ["_gunner", "_path"];
        private _seat = if (isNull _gunner) then { [] } else { _vehicle unitTurret _gunner };
        if (!isNull _gunner && {alive _gunner} && {vehicle _gunner == _vehicle} && {_seat isNotEqualTo []}) then {
            _gunner allowDamage false;
            _gunner setSkill ["aimingAccuracy", _settings get "aimingAccuracy"];
            _gunner setSkill ["aimingShake", _settings get "aimingShake"];
            _gunner setSkill ["aimingSpeed", _settings get "aimingSpeed"];
            _gunner setSkill ["spotDistance", _settings get "spotDistance"];
            _gunner setSkill ["spotTime", _settings get "spotTime"];
            _gunner setSkill ["courage", _settings get "courage"];
            // The original hardcoded these. Reload is set too, because AI Tweaks no longer applies its own.
            _gunner setSkill ["commanding", 1];
            _gunner setSkill ["general", 0.5];
            _gunner setSkill ["reloadSpeed", 0.5];
            _gunner setVariable ["RW_ac_turret", _seat, true];
            _crew pushBack _gunner;
            if (_settings get "lockPositions") then {
                _vehicle lockTurret [_seat, true];
                _locked pushBack _seat;
            };
        } else {
            if (!isNull _gunner) then { deleteVehicle _gunner };
        };
    } forEach _pending;

    if (_crew isEqualTo []) exitWith {
        call _fnc_drop;
        ["No gun positions are free."] call _fnc_tell
    };

    _vehicle setVariable ["RW_ac_crew", _crew, true];
    // Public so the machine that owns the group can move it again when the vehicle changes owner.
    _vehicle setVariable ["RW_ac_group", _group, true];
    _vehicle setVariable ["RW_ac_locked", _locked];
    _vehicle setVariable ["RW_ac_hasCrew", true, true];
    _vehicle setVariable ["RW_ac_processing", false];

    private _id = _vehicle getVariable ["RW_ac_id", ""];
    private _module = (missionNamespace getVariable ["RW_ac_modules", createHashMap]) get _id;
    if (!isNil "_module") then { (_module get "assigned") pushBack [_vehicle, _group] };

    // The group is still server-local here. Later owner changes are handled by the vehicle's Local handler.
    [_vehicle] call RW_fnc_acFollow;

    if (_settings get "debug") then {
        diag_log format ["RW AI Crew '%1': assigned %2 gunners to %3.", _id, count _crew, typeOf _vehicle];
    };
    [format ["AI crew assigned: %1 gunners.", count _crew]] call _fnc_tell;
};

// The pilot's machine owns the vehicle and seats them, so a slow one gets up to 15 s. After that, or once all of them sit
// (1 s at the least), whoever has a seat is the crew.
[
    {
        params ["_vehicle", "", "_pending", "", "", "", "_from"];
        time - _from >= 1 && {
            !alive _vehicle || {_pending findIf { alive (_x select 0) && {vehicle (_x select 0) != _vehicle} } == -1}
        }
    },
    _fnc_assign,
    [_vehicle, _group, _pending, _settings, _localCall, _callerOwner, time],
    15,
    _fnc_assign
] call CBA_fnc_waitUntilAndExecute;
