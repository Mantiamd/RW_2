/*
    Server-side init for the Time, Date & Weather module. One per mission. The import file's weather section
    replaces the Eden values entirely, the same way Player Options works. The module is mission-wide, so its result
    uses the fixed ID "weather": the date, clock and weather preset the backend can carry into the next cycle.

    Synced objects gain the ACE menu. The import cannot point at those objects, so the terminals stay an Eden
    concern. Default weather, date and time still come from the weather section.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_wx_active", false]) exitWith {
    ["Multiple Time, Date & Weather modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_wx_active = true;

private _import = ["weather"] call RW_fnc_getSettings;
private _settings = [[_logic, _import] select (count _import > 0)] call RW_fnc_wxParseSettings;

if !(["weather", "Time, Date & Weather"] call RW_fnc_claimId) exitWith { true };

RW_wx_settings = _settings;
RW_wx_current = _settings get "defaultWeather";
[] call RW_fnc_wxReport;

private _netIds = [];
{
    private _netId = netId _x;
    if (_netId != "") then { _netIds pushBack _netId };
} forEach ((synchronizedObjects _logic) select { !(_x isKindOf "Logic") });

// The mission clock and weather are still settling when modules run.
[{
    params ["_settings"];
    [
        _settings get "defaultWeather",
        _settings get "transitionTime",
        _settings get "defaultTime",
        _settings get "defaultDate"
    ] call RW_fnc_wxApply;
}, [_settings], 3] call CBA_fnc_waitAndExecute;

if (_netIds isNotEqualTo []) then {
    [_settings get "adminOnly", _settings get "enableTimeControl", _netIds] remoteExec ["RW_fnc_wxMenu", 0, "RW_wx"];
};

if (_settings get "debug") then {
    diag_log format [
        "RW Weather: %1 over %2 seconds, date %3, time %4, %5 terminals.",
        _settings get "defaultWeather",
        _settings get "transitionTime",
        _settings get "defaultDate",
        _settings get "defaultTime",
        count _netIds
    ];
};

true
