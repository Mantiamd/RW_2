/*
    Server-side init for the Field Index module. Developer tool in RW_Indexing: no instruction, ID or result.
    Probes the ground surface at the module, or scans the whole map and copies the field index to the clipboard.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _mode = _logic getVariable ["Mode", "scan"];

// copyToClipboard only works where there is a screen, so a dedicated server has nowhere to put a map scan.
if (_mode isEqualTo "scan" && isDedicated) exitWith {
    ["Field Index map scan only works in single player or a player-hosted session, so it was skipped."] call RW_fnc_warn;
    true
};

private _keywords = [_logic getVariable ["Keywords", "rice paddy crop wheat corn maize plantation"]] call RW_fnc_parseList;
private _explicit = [_logic getVariable ["Surfaces", ""]] call RW_fnc_parseList;
if (_explicit isEqualTo [] && {_keywords isEqualTo []}) then {
    ["Field Index has no surface names and no keywords, so nothing can match."] call RW_fnc_warn;
};

private _modulePos = getPosATL _logic;
private _settings = [
    _mode,
    [_modulePos select 0, _modulePos select 1, 0],
    (_logic getVariable ["ScanStep", 20]) max 1,
    (_logic getVariable ["MinCells", 4]) max 1,
    _logic getVariable ["MaxHeightDiff", 2],
    (_logic getVariable ["MaxWaterDepth", 0.3]) max 0,
    _keywords,
    _explicit,
    (_logic getVariable ["ProbeRadius", 40]) max 1,
    _logic getVariable ["DrawMarkers", false]
];

_settings spawn {
    params ["_mode", "_pos", "_step", "_minCells", "_maxHeight", "_maxWater", "_keywords", "_explicit", "_radius", "_draw"];

    private _fnc_report = {
        private _message = "RW Field Index: " + _this;
        diag_log _message;
        if (hasInterface) then {
            hint _message;
            systemChat _message;
        };
    };

    if (_mode isEqualTo "scan") exitWith {
        private _start = diag_tickTime;
        ([_step, _minCells, _maxHeight, _maxWater, _keywords, _explicit, _draw] call RW_fnc_fiScan) params ["_text", "_fieldCount", "_cellCount"];
        copyToClipboard _text;
        (format ["scan copied %1 fields from %2 cells to the clipboard (%3 characters, %4 s). Paste them into a .txt file.",
            _fieldCount, _cellCount, count _text, round (diag_tickTime - _start)]) call _fnc_report;
    };

    ([_pos, _keywords, _explicit, _radius] call RW_fnc_fiProbe) params ["_summary", "_details"];
    { diag_log ("RW Field Index probe: " + _x) } forEach _details;
    _summary call _fnc_report;
};

true
