/*
    Claims an ID for a system's export result. Returns true when the ID was free, or false after warning when
    another system already claimed it. _label names the claiming system in the warning, for example "Foot Patrol".
    Server only.
*/
params [["_id", "", [""]], ["_label", "", [""]]];

if (!isServer) exitWith { false };

// Results from every system share one table keyed by ID, so a duplicate would overwrite another system's outcome.
// Created lazily because systems claim IDs during module init, which can run before or without Campaign Core.
private _ids = missionNamespace getVariable "RW_core_ids";
if (isNil "_ids") then {
    _ids = createHashMap;
    RW_core_ids = _ids;
};

private _owner = _ids get _id;
if (!isNil "_owner") exitWith {
    [format ["%1 ID '%2' is already used by %3, so this one was skipped.", _label, _id, _owner]] call RW_fnc_warn;
    false
};

_ids set [_id, _label];
true
