/*
    Returns one module's section of the import file's settings as a hashmap. An empty hashmap means the module
    should use its Eden values: there is no Campaign Core module, or the import file has no section for it.
    Server only. Waits for Campaign Core to finish loading, so it must be called from scheduled code.
*/
params [["_section", "", [""]]];

if (!isServer) exitWith { createHashMap };

// Eden values alone are a complete configuration, so a mission without Campaign Core is normal.
if ((entities "RW_Core_Module") isEqualTo []) exitWith { createHashMap };

// functionPriority alone can't guarantee Campaign Core ran first: the module framework stops waiting on a priority group after 2 seconds.
waitUntil { missionNamespace getVariable ["RW_core_importDone", false] };

private _data = [(missionNamespace getVariable ["RW_core_settings", createHashMap]) getOrDefault [_section, []]] call RW_fnc_pairsToHashMap;
if (isNil "_data") exitWith {
    [format ["Import settings section '%1' is malformed, so Eden values are used.", _section]] call RW_fnc_warn;
    createHashMap
};

_data
