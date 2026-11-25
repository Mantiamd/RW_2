/*
    Admin client: shows a Performance Monitoring report from RW_fnc_pmReport as a hint. An empty report clears it.
*/
params [["_report", createHashMap, [createHashMap]]];

if (!hasInterface) exitWith {};
if (count _report == 0) exitWith { hintSilent "" };

private _fnc_fps = {
    private _color = call {
        if (_this >= 40) exitWith { "#80FF80" };
        if (_this >= 25) exitWith { "#FFFF00" };
        if (_this >= 15) exitWith { "#FFA500" };
        "#FF4040"
    };
    format ["<t color='%1'>%2</t>", _color, _this]
};

private _fnc_machine = {
    params ["_name", "_metrics"];
    if (count _metrics == 0) exitWith { format ["<t color='#AAAAAA'>%1: no reply</t><br/>", _name] };
    format ["%1: FPS %2 (min %3)<br/>   AI %4 | groups %5 | scripts %6<br/>", _name,
        (_metrics get "fps") call _fnc_fps, (_metrics get "fpsMin") call _fnc_fps,
        _metrics get "localAI", _metrics get "localGroups", _metrics get "scripts"]
};

private _text = "<t size='1.1' color='#FFD700'>RW Performance</t><br/>";
_text = _text + ([_report get "serverName", _report get "server"] call _fnc_machine);
{
    _text = _text + (_x call _fnc_machine);
} forEach (_report get "headless");
// On the host this machine is the server, already shown above.
if (!isServer) then {
    _text = _text + format ["Your machine: FPS %1<br/>", (round diag_fps) call _fnc_fps];
};

private _world = _report get "world";
(_world get "groupsBySide") params ["_west", "_east", "_independent", "_civilian"];
_text = _text + format ["<br/>Players %1 | AI %2<br/>Groups %3 (W %4 E %5 I %6 C %7)<br/>Dynamic sim groups %8<br/>Vehicles %9 | dead %10<br/>Markers %11 | waypoints %12<br/>",
    _world get "players", _world get "ai", _world get "groups", _west, _east, _independent, _civilian,
    _world get "dynSimGroups", _world get "vehicles", _world get "dead", _world get "markers", _world get "waypoints"];
if ("missionObjects" in _report) then {
    _text = _text + format ["Mission objects %1<br/>", _report get "missionObjects"];
};

private _systems = _report get "systems";
if (_systems isNotEqualTo []) then {
    _text = _text + "<br/><t color='#87CEEB'>RW systems (groups / units / vehicles)</t><br/>";
    // Only the active ones, so the hint stays short. The RPT line keeps every system.
    private _active = _systems select { ((_x select 1) + (_x select 2) + (_x select 3)) > 0 };
    if (_active isEqualTo []) then { _text = _text + "None active<br/>" };
    {
        _x params ["_label", "_groups", "_units", "_vehicles"];
        _text = _text + format ["%1: %2 / %3 / %4<br/>", _label, _groups, _units, _vehicles];
    } forEach _active;
};

hintSilent parseText format ["<t align='left' size='0.9'>%1</t>", _text];
