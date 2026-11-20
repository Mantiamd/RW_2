/*
    Records the start of one radio call. Server only. The client sends the radio ID and the classname it believes
    the call is on; the server reads the classname from the ID when ACRE can, so a mismatched classname is ignored.

    An empty team-radio battery does not start a tracked call. The radio is switched off here as well as on the
    client, because the client's battery figure can be older than the server's.
*/
params [["_radioId", "", [""]], ["_base", "", [""]], ["_unit", objNull, [objNull]]];

if (!isServer || {isNil "RW_rd_settings"} || {_radioId isEqualTo ""} || {isNull _unit}) exitWith {};

private _settings = RW_rd_settings;
private _class = toLower _base;
if (!isNil "acre_api_fnc_getBaseRadio") then {
    private _fromId = [_radioId] call acre_api_fnc_getBaseRadio;
    if (_fromId isEqualType "" && {_fromId isNotEqualTo ""}) then { _class = toLower _fromId };
};

private _team = _class in (_settings get "teamRadios");
private _survival = _class in (_settings get "survivalRadios");
if (!_team && {!_survival}) exitWith {};

// An exempt group skips the team net. A survival call is still recorded so hunters can be sent.
private _name = toLower groupId group _unit;
if (!_survival && {(_settings get "exemptGroups") findIf { _name find _x >= 0 } != -1}) exitWith {};

private _blocked = false;
if (_team && {_settings get "enableBattery"}) then {
    private _level = RW_rd_batteries getOrDefault [_radioId, _settings get "batteryCapacity"];
    if (_level <= 0) then {
        _blocked = true;
        [[_radioId], {
            params ["_id"];
            if (isNil "acre_sys_data_fnc_dataEvent") exitWith {};
            [_id, "setOnOffState", 0] call acre_sys_data_fnc_dataEvent;
            hint "Radio battery depleted";
        }] remoteExec ["call", _unit];
    };
};
if (_blocked) exitWith {};

RW_rd_starts set [_radioId, serverTime];

if (_settings get "debug") then {
    diag_log format ["RW Radio: %1 started on %2 (%3).", name _unit, _radioId, _class];
};
