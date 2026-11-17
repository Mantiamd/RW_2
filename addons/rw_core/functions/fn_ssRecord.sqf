/*
    Records that _unit filled a can at the Soil Sample site _id, under the full can's magazine ID _canId, so the
    Intel Turn-In can credit the site when the can is handed in. A can filled at a site that has since completed is
    not recorded and counts as ordinary intel. Server only; sent by RW_fnc_ssCollect.
*/
params [["_id", "", [""]], ["_unit", objNull, [objNull]], ["_canId", "", [""]]];

if (!isServer || {_canId isEqualTo ""} || {isNil "RW_soilSample_objectives"}) exitWith {};

private _objective = RW_soilSample_objectives get _id;
if (isNil "_objective") exitWith {};

if (isNil "RW_soilSample_cans") then { RW_soilSample_cans = createHashMap };
RW_soilSample_cans set [_canId, _objective];

_objective set ["samplesCollected", (_objective get "samplesCollected") + 1];
[_objective] call RW_fnc_ssReport;

if ((_objective get "settings") get "debug") then {
    diag_log format ["RW Soil Sample '%1': sample collected by %2 (%3), can %4.", _id, name _unit, groupId group _unit, _canId];
};
