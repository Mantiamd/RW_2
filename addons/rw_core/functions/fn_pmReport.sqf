/*
    Builds the Performance Monitoring report: server and headless client metrics, world counts and active RW
    systems. _full adds the mission object count, which walks every object, so only one-off snapshots ask for it.
    Server only.
*/
params [["_full", false, [false]]];

private _settings = RW_perfMonitor_settings;
private _units = allUnits;
private _groups = allGroups;

private _waypoints = 0;
{ _waypoints = _waypoints + count waypoints _x } forEach _groups;

private _world = createHashMapFromArray [
    ["players", count (allPlayers - entities "HeadlessClient_F")],
    ["ai", { !isPlayer _x } count _units],
    ["groups", count _groups],
    ["groupsBySide", [west, east, independent, civilian] apply { private _side = _x; { side _x isEqualTo _side } count _groups }],
    ["dynSimGroups", { dynamicSimulationEnabled _x } count _groups],
    // vehicles also returns weapon holders, which aren't AllVehicles.
    ["vehicles", { _x isKindOf "AllVehicles" } count vehicles],
    ["dead", count allDeadMen],
    ["markers", count allMapMarkers],
    ["waypoints", _waypoints]
];

private _headless = [];
if (_settings get "includeHeadless") then {
    // Two missed updates in a row means the headless client is busy or gone, so stale numbers aren't shown.
    private _maxAge = 2 * (_settings get "updateInterval") + 1;
    _headless = (entities "HeadlessClient_F") apply {
        private _name = vehicleVarName _x;
        if (_name isEqualTo "") then { _name = format ["HC %1", owner _x] };
        (RW_perfMonitor_headless getOrDefault [owner _x, [createHashMap, -1e9]]) params ["_metrics", "_received"];
        [_name, [createHashMap, _metrics] select (diag_tickTime - _received <= _maxAge)]
    };
};

// Each system tags the units and vehicles it spawns, so active ones are counted without a registry of their own.
private _systems = [];
if (_settings get "includeSystems") then {
    _systems = [
        ["Area patrols", "RW_areaPatrol"],
        ["Foot patrols", "RW_footPatrol"],
        ["Convoys", "RW_convoy"],
        ["Waterway boats", "RW_waterway_lane"],
        ["Civilian traffic", "RW_civilianTraffic"],
        ["Objective defenders", "RW_objective"]
    ] apply {
        _x params ["_label", "_var"];
        private _tagged = _units select { !isNil { _x getVariable _var } };
        private _taggedGroups = [];
        { _taggedGroups pushBackUnique group _x } forEach _tagged;
        [_label, count _taggedGroups, count _tagged, { alive _x && {!isNil { _x getVariable _var }} } count vehicles]
    };
};

private _report = createHashMapFromArray [
    ["server", [] call RW_fnc_pmCollect],
    ["serverName", ["Host", "Server"] select isDedicated],
    ["headless", _headless],
    ["world", _world],
    ["systems", _systems]
];
if (_full) then { _report set ["missionObjects", count allMissionObjects "All"] };

_report
