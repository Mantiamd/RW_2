/*
    Server: removes the crew from one vehicle. A forced call comes from the vehicle being destroyed, and does not
    need a driver, so it is refused when a client sent it. The action call is checked the same way as a request.
*/
if (!isServer) exitWith {};

params [["_vehicle", objNull, [objNull]], ["_forced", false, [true]], ["_unit", objNull, [objNull]]];

if (isNull _vehicle) exitWith {};

private _callerOwner = remoteExecutedOwner;
private _localCall = _callerOwner in [0, clientOwner];
if (_forced && {!_localCall}) exitWith {};
private _fnc_tell = {
    params ["_text"];
    if (_forced) exitWith {};
    if (_localCall) then {
        systemChat _text;
    } else {
        if (_callerOwner > 0) then { [_text] remoteExec ["systemChat", _callerOwner] };
    };
};

// exitWith inside this block would only leave the block, so a failed check is recorded and handled below.
private _reject = "";
if (!_forced) then {
    private _ownsUnit = if (_localCall) then { local _unit } else { owner _unit == _callerOwner };
    if (isNull _unit || {!alive _unit} || {!isPlayer _unit} || {!_ownsUnit} || {_unit != driver _vehicle}) then {
        _reject = "skip";
    } else {
        if !(_vehicle getVariable ["RW_ac_hasCrew", false]) then {
            _reject = "This vehicle has no crew.";
        } else {
            private _settings = _vehicle getVariable ["RW_ac_settings", createHashMap];
            if (_settings getOrDefault ["requireEngineOff", true] && {isEngineOn _vehicle}) then {
                _reject = "Shut the engine down before dismissing crew.";
            };
        };
    };
};
if (_reject isEqualTo "skip") exitWith {};
if (_reject isNotEqualTo "") exitWith { [_reject] call _fnc_tell };
if !(_vehicle getVariable ["RW_ac_hasCrew", false]) exitWith {};

private _count = count (_vehicle getVariable ["RW_ac_crew", []]);
[_vehicle] call RW_fnc_acRelease;

private _id = _vehicle getVariable ["RW_ac_id", ""];
private _module = (missionNamespace getVariable ["RW_ac_modules", createHashMap]) get _id;
if (!isNil "_module") then {
    _module set ["assigned", (_module get "assigned") select { !((_x select 0) isEqualTo _vehicle) }];
};

private _settings = _vehicle getVariable ["RW_ac_settings", createHashMap];
if (_settings getOrDefault ["debug", false]) then {
    diag_log format ["RW AI Crew '%1': dismissed %2 gunners from %3.", _id, _count, typeOf _vehicle];
};
[format ["AI crew dismissed: %1 removed.", _count]] call _fnc_tell;
