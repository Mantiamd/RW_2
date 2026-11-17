/*
    One Performance Monitoring update, run by the server loop every update interval. Sends the report to the admins
    watching the live view and writes the RPT summary when it is due. Server only.
*/
private _settings = RW_perfMonitor_settings;
private _interval = _settings get "updateInterval";

// A remote admin who logs out or disconnects no longer passes, so the list cleans itself.
RW_perfMonitor_viewers = RW_perfMonitor_viewers select { (hasInterface && {_x == clientOwner}) || {admin _x == 2} };

private _logging = _settings get "logToRpt";
private _logDue = _logging && {diag_tickTime >= RW_perfMonitor_nextLog};

// Headless replies arrive after this tick, so they are requested a tick before a log is due as well.
if ((_settings get "includeHeadless") && {RW_perfMonitor_viewers isNotEqualTo [] || {_logging && {diag_tickTime + _interval >= RW_perfMonitor_nextLog}}}) then {
    { [] remoteExec ["RW_fnc_pmHeadlessRequest", owner _x] } forEach (entities "HeadlessClient_F");
};

if (RW_perfMonitor_viewers isEqualTo [] && !_logDue) exitWith {};

private _report = [false] call RW_fnc_pmReport;

if (RW_perfMonitor_viewers isNotEqualTo []) then {
    [_report] remoteExec ["RW_fnc_pmShow", RW_perfMonitor_viewers];
};

if (_logDue) then {
    RW_perfMonitor_nextLog = diag_tickTime + (_settings get "rptInterval");

    private _fnc_machine = {
        params ["_name", "_metrics"];
        if (count _metrics == 0) exitWith { format ["%1 no reply", _name] };
        format ["%1 fps %2 min %3 ai %4 groups %5 scripts %6", _name, _metrics get "fps", _metrics get "fpsMin",
            _metrics get "localAI", _metrics get "localGroups", _metrics get "scripts"]
    };

    private _world = _report get "world";
    diag_log format ["RW Perf: %1 | players %2 ai %3 groups %4 (W/E/I/C %5) dynsim %6 | vehicles %7 dead %8 | markers %9 waypoints %10",
        [_report get "serverName", _report get "server"] call _fnc_machine,
        _world get "players", _world get "ai", _world get "groups", (_world get "groupsBySide") joinString "/",
        _world get "dynSimGroups", _world get "vehicles", _world get "dead", _world get "markers", _world get "waypoints"];
    {
        diag_log format ["RW Perf: %1", _x call _fnc_machine];
    } forEach (_report get "headless");

    private _systems = _report get "systems";
    if (_systems isNotEqualTo []) then {
        diag_log format ["RW Perf: systems (groups/units/vehicles) %1",
            (_systems apply { format ["%1 %2/%3/%4", _x select 0, _x select 1, _x select 2, _x select 3] }) joinString ", "];
    };
};
