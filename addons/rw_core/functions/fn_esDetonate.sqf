/*
    Server: counts one detonation and reports it. The explosion itself already happened where the unit was local.
*/
params [["_unit", objNull, [objNull]]];

if (!isServer || {isNil "RW_es_result"}) exitWith {};

RW_es_result set ["detonations", (RW_es_result get "detonations") + 1];
[] call RW_fnc_esReport;

private _settings = missionNamespace getVariable "RW_es_settings";
if (!isNil "_settings" && {_settings get "debug"}) then {
    diag_log format ["RW Eldest Son: %1 detonated.", typeOf _unit];
};
