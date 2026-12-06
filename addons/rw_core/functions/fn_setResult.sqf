/*
    Records a result under an ID for the #rwexport results section. Recording the same ID again replaces it,
    so modules can call this whenever their outcome changes. The result is a [["key", value], ...] array.
    Server only.
*/
params [["_id", "", [""]], ["_result", [], [[]]]];

if (!isServer) exitWith {};

// Created lazily because modules may record results before Campaign Core runs, or without it.
private _results = missionNamespace getVariable "RW_core_results";
if (isNil "_results") then {
    _results = createHashMap;
    RW_core_results = _results;
};

_results set [_id, _result];

// Marks the export changed for the automatic RPT copy (RW_fnc_exportAuto). The refreshes RW_fnc_exportBuild runs
// record results too, and those are part of the copy being built, so they don't count.
if !(missionNamespace getVariable ["RW_core_exportBuilding", false]) then {
    RW_core_exportDirtyAt = diag_tickTime;
    if ((missionNamespace getVariable ["RW_core_exportDirtySince", -1]) < 0) then { RW_core_exportDirtySince = diag_tickTime };
};
