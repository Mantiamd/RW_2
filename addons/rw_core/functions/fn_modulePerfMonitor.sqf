/*
    Server-side init for the Performance Monitoring module. Starts the server loop that feeds admins watching the
    live view and writes the RPT summary. Admins turn the view on with #rwperf or the ACE menu (RW_fnc_pmRequest).
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

// A second loop would double the RPT summary and the headless client requests.
if (!isNil "RW_perfMonitor_settings") exitWith {
    ["Multiple Performance Monitoring modules placed. Only the first is used."] call RW_fnc_warn;
    true
};

private _spec = [
    ["updateInterval", "UpdateInterval", 5],
    ["includeHeadless", "IncludeHeadless", true],
    ["includeSystems", "IncludeSystems", true],
    ["logToRpt", "LogToRpt", true],
    ["rptInterval", "RptInterval", 60]
];
private _settings = [_logic, _spec, "Performance Monitoring"] call RW_fnc_readSettings;
_settings set ["updateInterval", (_settings get "updateInterval") max 1];
// The log is written from the loop, so it can't be more frequent than the loop.
_settings set ["rptInterval", (_settings get "rptInterval") max (_settings get "updateInterval")];

RW_perfMonitor_settings = _settings;
RW_perfMonitor_viewers = [];
RW_perfMonitor_headless = createHashMap;
RW_perfMonitor_nextLog = diag_tickTime + (_settings get "rptInterval");

[RW_fnc_pmTick, _settings get "updateInterval"] call CBA_fnc_addPerFrameHandler;

true
