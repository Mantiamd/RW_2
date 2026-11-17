/*
    Server-side init for the Building Index module. Developer tool in RW_Indexing: no instruction, ID or result.
    Probes the buildings near the module, or scans the whole map and copies the index to the clipboard.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _mode = _logic getVariable ["Mode", "scan"];

// copyToClipboard only works where there is a screen, so a dedicated server has nowhere to put a map scan.
if (_mode isEqualTo "scan" && isDedicated) exitWith {
    ["Building Index map scan only works in single player or a player-hosted session, so it was skipped."] call RW_fnc_warn;
    true
};

private _typeText = _logic getVariable ["BuildingTypes", "house building church chapel fuelstation hospital ruin"];
private _types = [[_typeText] call RW_fnc_parseList, "Building Index"] call RW_fnc_biTypes;
if (_types isEqualTo []) then {
    ["Building Index has no valid building types, so it uses houses and buildings."] call RW_fnc_warn;
    _types = ["HOUSE", "BUILDING"];
};

private _modulePos = getPosATL _logic;
private _settings = [
    _mode,
    [_modulePos select 0, _modulePos select 1, 0],
    _types,
    (_logic getVariable ["JoinDistance", 60]) max 0,
    (_logic getVariable ["ProbeRadius", 80]) max 1,
    _logic getVariable ["DrawMarkers", false]
];

_settings spawn {
    params ["_mode", "_pos", "_types", "_join", "_radius", "_draw"];

    private _fnc_report = {
        private _message = "RW Building Index: " + _this;
        diag_log _message;
        if (hasInterface) then {
            hint _message;
            systemChat _message;
        };
    };

    if (_mode isEqualTo "scan") exitWith {
        private _start = diag_tickTime;
        ([_types, _join, _draw] call RW_fnc_biScan) params ["_text", "_buildingCount", "_villageCount"];
        copyToClipboard _text;
        (format ["scan copied %1 buildings in %2 villages to the clipboard (%3 characters, %4 s). Paste them into a .txt file.",
            _buildingCount, _villageCount, count _text, round (diag_tickTime - _start)]) call _fnc_report;
    };

    ([_pos, _types, _radius] call RW_fnc_biProbe) params ["_summary", "_details"];
    { diag_log ("RW Building Index probe: " + _x) } forEach _details;
    _summary call _fnc_report;
};

true
