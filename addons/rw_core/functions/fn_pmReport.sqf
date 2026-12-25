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

// Each system tags the units (or the groups) it spawns, so active ones are counted without a registry of their own.
// [label, variable, true when the variable is on the group]. A unit may carry two tags, for example a captive
// that is also an objective's, so it can count under both. AI with none of them are listed as Other AI, so a
// system that spawns untagged AI still shows up.
private _systems = [];
if (_settings get "includeSystems") then {
    private _ai = _units select { !isPlayer _x };
    private _counted = [];
    // Filtered once: the loop below asks for it for every system.
    private _allVehicles = vehicles select { alive _x && {_x isKindOf "AllVehicles"} };
    _systems = [
        ["Area patrols", "RW_areaPatrol", false],
        ["Foot patrols", "RW_footPatrol", false],
        ["Convoys", "RW_convoy", false],
        ["Mounted QRF", "RW_mq_response", true],
        ["Reinforcements", "RW_rf_party", true],
        ["Radio groups", "RW_rd_point", true],
        ["Trackers", "RW_tracker", false],
        ["Waterway boats", "RW_waterway_lane", false],
        ["Boat routes", "RW_boatRoute", false],
        ["Logistics routes", "RW_lr_role", false],
        ["Near ambushes", "RW_na_site", false],
        ["Waterway ambushes", "RW_wy_site", false],
        ["Objective defenders", "RW_objective", false],
        ["Camps", "RW_camp", false],
        ["Static defenses", "RW_staticDefense", false],
        ["Captives", "RW_captive", false],
        ["Brightlight pilots", "RW_bl_pilot", false],
        ["Bad civis", "RW_bc_ready", false],
        ["Kit Carson", "RW_kitCarson", false],
        ["Civilian activity", "RW_civilianActivity", false],
        ["Civilian traffic", "RW_civilianTraffic", false],
        ["Civilian trail patrols", "RW_tp_patrol", false],
        // The invisible aim points Tracker signal shots and Near Ambush suppression fire at.
        ["Signal targets", "RW_signalTarget", false]
    ] apply {
        _x params ["_label", "_var", "_onGroup"];
        private _tagged = if (_onGroup) then {
            _ai select { !isNil { (group _x) getVariable _var } }
        } else {
            _ai select { !isNil { _x getVariable _var } }
        };
        private _taggedGroups = [];
        private _taggedVehicles = _allVehicles select { !isNil { _x getVariable _var } };
        {
            _taggedGroups pushBackUnique group _x;
            if (!isNull objectParent _x) then { _taggedVehicles pushBackUnique objectParent _x };
        } forEach _tagged;
        _counted append _tagged;
        [_label, count _taggedGroups, count _tagged, count _taggedVehicles]
    };
    private _other = _ai - _counted;
    private _otherGroups = [];
    private _otherVehicles = [];
    {
        _otherGroups pushBackUnique group _x;
        if (!isNull objectParent _x) then { _otherVehicles pushBackUnique objectParent _x };
    } forEach _other;
    _systems pushBack ["Other AI", count _otherGroups, count _other, count _otherVehicles];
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
