/*
    Server-side init for the Water Network Export module. Developer tool: probes how the terrain represents water
    at the module, or scans the whole map's waterways and copies them to the clipboard for the mission planning app.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _mode = _logic getVariable ["Mode", "scan"];

// copyToClipboard only works on the server in multiplayer, so a dedicated server has nowhere to put the text.
if (_mode isEqualTo "scan" && isDedicated) exitWith {
    ["Water Network Export map scan only works in single player or a player-hosted session, so it was skipped."] call RW_fnc_warn;
    true
};

private _modulePos = getPosATL _logic;
private _settings = [
    _mode,
    [_modulePos select 0, _modulePos select 1, 0],
    (_logic getVariable ["MinWaterDepth", 0.3]) max 0,
    (_logic getVariable ["ScanStep", 0]) max 0,
    (_logic getVariable ["SimplifyTolerance", 5]) max 0,
    _logic getVariable ["DrawMarkers", false],
    (_logic getVariable ["MinChannelWidth", 10]) max 0,
    (_logic getVariable ["MinChannelDepth", 0.8]) max 0,
    (_logic getVariable ["MinNetworkLength", 600]) max 0,
    (_logic getVariable ["MinSpurLength", 600]) max 0
];

_settings spawn {
    params ["_mode", "_pos", "_minDepth", "_step", "_tolerance", "_draw", "_minWidth", "_navDepth", "_minNetwork", "_minSpur"];

    private _fnc_report = {
        private _message = "RW Water Export: " + _this;
        diag_log _message;
        if (hasInterface) then {
            hint _message;
            systemChat _message;
        };
    };

    if (_mode isEqualTo "scan") exitWith {
        private _start = diag_tickTime;
        ([_step, _minDepth, _tolerance, _draw, _minWidth, _navDepth, _minNetwork, _minSpur] call RW_fnc_wnExportBuild) params ["_text", "_bodyCount", "_nodeCount", "_lineCount", "_cellCount", "_cellSize"];
        copyToClipboard _text;
        (format ["scan copied %1 lines and %2 nodes in %3 water bodies to the clipboard (%4 water cells of %5 m, %6 characters, %7 s). Paste them into a .txt file.",
            _lineCount, _nodeCount, _bodyCount, _cellCount, (round (_cellSize * 100)) / 100, count _text, round (diag_tickTime - _start)]) call _fnc_report;
    };

    ([_pos] call RW_fnc_wnProbe) params ["_summary", "_details"];
    { diag_log ("RW Water Export probe: " + _x) } forEach _details;
    _summary call _fnc_report;
};

true
