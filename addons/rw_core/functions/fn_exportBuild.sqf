/*
    Builds the mission export: refreshes the results that drift after their last change, then returns the export
    array. Used by #rwexport, the RPT copies (RW_fnc_exportLog) and the RW Test import run, so all of them carry the
    same content. Server only.
*/
if (!isServer) exitWith { [] };

private _export = [];

// Unscheduled, so a result recorded by another script can't land between the refresh and the copy and be missed.
// The refreshes record results themselves, and those must not count as new changes for the automatic RPT copy.
isNil {
    // A result recorded from here on is newer than this copy, so it marks the export changed again (RW_fnc_setResult).
    RW_core_exportDirtyAt = -1;
    RW_core_exportDirtySince = -1;
    RW_core_exportBuilding = true;

    // Munitions that went off since the last change are dropped here, and each claymore's owner is read from the clacker lists.
    if (missionNamespace getVariable ["RW_em_ready", false]) then {
        [] call RW_fnc_emCapture;
    };

    // Sensors are physics objects, so each position is read again here, and recovered ones are dropped.
    if (missionNamespace getVariable ["RW_sn_ready", false]) then {
        [] call RW_fnc_snReport;
    };

    // Bodies and bags are carried, dragged and loaded, so each position is read again here, and recovered ones are dropped.
    if (missionNamespace getVariable ["RW_rm_ready", false]) then {
        [true] call RW_fnc_rmTick;
    };

    // The pilot keeps moving after the last state change, so his grid is read again here.
    [] call RW_fnc_blCapture;

    // The mission clock keeps running after the last weather or time change, so the date and time are read again here.
    [] call RW_fnc_wxReport;

    RW_core_exportBuilding = false;

    _export = [
        ["header", [
            ["type", "export"],
            ["campaignId", missionNamespace getVariable ["RW_core_campaignId", ""]],
            ["map", worldName],
            ["cycle", missionNamespace getVariable ["RW_core_cycle", -1]],
            ["formatVersion", missionNamespace getVariable ["RW_core_formatVersion", 1]]
        ]],
        ["rwVersion", getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion")],
        ["results", (missionNamespace getVariable ["RW_core_results", createHashMap]) toArray false]
    ];
};

// A script error in the block above ends it early. The flag must not stay set, or no later change would be exported.
RW_core_exportBuilding = false;

_export
