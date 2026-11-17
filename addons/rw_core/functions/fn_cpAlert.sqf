/*
    Stands a Camp's sitting sentries up and sends them into combat. Called once by the camp's watcher or event
    handlers; later calls do nothing. The camp stays alerted for the rest of the mission. Server only.
*/
params [["_camp", createHashMap, [createHashMap]]];

if (!isServer || {_camp get "alerted"}) exitWith {};
_camp set ["alerted", true];

private _group = _camp get "group";
{
    if (alive _x) then {
        _x enableSimulationGlobal true;
        _x setVariable ["RW_cp_sitting", false];
        _x setUnitPos "AUTO";
        _x enableAI "ANIM";
        _x enableAI "MOVE";
        _x enableAI "PATH";
        // Same JIP ID as the sit animation, so this replaces it and joining players don't see the unit sitting.
        [_x, ""] remoteExec ["switchMove", 0, _x];
    };
} forEach units _group;
_group setBehaviour "COMBAT";
_group setCombatMode "RED";

[_camp] call RW_fnc_cpReport;

if (_camp get "debug") then {
    diag_log format ["RW Camp '%1': alerted, %2 sentries standing up.", _camp get "id", {alive _x} count units _group];
};
