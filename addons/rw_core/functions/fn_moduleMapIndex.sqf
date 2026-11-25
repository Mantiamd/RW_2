/*
    Server-side init for the Map Index module. Developer tool in RW_Indexing: no instruction, ID or result.
    Runs the road, water, building, field and flat-area map scans in one pass and copies them to the clipboard
    as one bundle (RW_fnc_miBundle). The individual index modules stay for probes and single scans.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

// copyToClipboard only works where there is a screen, so a dedicated server has nowhere to put a map scan.
if (isDedicated) exitWith {
    ["Map Index only works in single player or a player-hosted session, so it was skipped."] call RW_fnc_warn;
    true
};

private _include = [
    _logic getVariable ["IncludeRoads", true],
    _logic getVariable ["IncludeWater", true],
    _logic getVariable ["IncludeBuildings", true],
    _logic getVariable ["IncludeFields", true],
    _logic getVariable ["IncludeFlatAreas", true]
];
if !(true in _include) exitWith {
    ["Map Index has every index switched off, so it was skipped."] call RW_fnc_warn;
    true
};
_include params ["_doRoads", "_doWater", "_doBuildings", "_doFields", "_doFlat"];

private _draw = _logic getVariable ["DrawMarkers", false];
private _jobs = [];

if (_doRoads) then {
    private _types = [[_logic getVariable ["RoadTypes", "trail track road mainroad hidden"]] call RW_fnc_parseList, "Map Index"] call RW_fnc_rnParseTypes;
    if (_types isEqualTo []) then {
        ["Map Index has no valid road types, so it exports all of them."] call RW_fnc_warn;
        _types = ["TRAIL", "TRACK", "ROAD", "MAIN ROAD", "HIDE"];
    };
    _jobs pushBack ["roads", RW_fnc_rnExportBuild, [_types, (_logic getVariable ["RoadSimplify", 5]) max 0, _draw],
        "%1 nodes in %2 lines from %3 segments"];
};

if (_doWater) then {
    _jobs pushBack ["water", RW_fnc_wnExportBuild, [
        (_logic getVariable ["WaterScanStep", 0]) max 0,
        (_logic getVariable ["WaterMinDepth", 0.3]) max 0,
        (_logic getVariable ["WaterSimplify", 5]) max 0,
        _draw,
        (_logic getVariable ["WaterMinChannelWidth", 10]) max 0,
        (_logic getVariable ["WaterMinChannelDepth", 0.8]) max 0,
        (_logic getVariable ["WaterMinNetworkLength", 600]) max 0,
        (_logic getVariable ["WaterMinSpurLength", 600]) max 0
    ], "%1 water bodies, %2 nodes and %3 lines"];
};

if (_doBuildings) then {
    private _types = [[_logic getVariable ["BuildingTypes", "house building church chapel fuelstation hospital ruin"]] call RW_fnc_parseList, "Map Index"] call RW_fnc_biTypes;
    if (_types isEqualTo []) then {
        ["Map Index has no valid building types, so it uses houses and buildings."] call RW_fnc_warn;
        _types = ["HOUSE", "BUILDING"];
    };
    _jobs pushBack ["buildings", RW_fnc_biScan, [_types, (_logic getVariable ["JoinDistance", 60]) max 0, _draw],
        "%1 buildings in %2 villages"];
};

if (_doFields) then {
    private _keywords = [_logic getVariable ["FieldKeywords", "rice paddy crop wheat corn maize plantation"]] call RW_fnc_parseList;
    private _explicit = [_logic getVariable ["FieldSurfaces", ""]] call RW_fnc_parseList;
    if (_explicit isEqualTo [] && {_keywords isEqualTo []}) then {
        ["Map Index has no field surface names and no keywords, so no fields can match."] call RW_fnc_warn;
    };
    _jobs pushBack ["fields", RW_fnc_fiScan, [
        (_logic getVariable ["FieldScanStep", 20]) max 1,
        (_logic getVariable ["FieldMinCells", 4]) max 1,
        _logic getVariable ["FieldMaxHeightDiff", 2],
        (_logic getVariable ["FieldMaxWaterDepth", 0.3]) max 0,
        _keywords,
        _explicit,
        _draw
    ], "%1 fields from %2 cells"];
};

if (_doFlat) then {
    private _radii = ([_logic getVariable ["FlatScanRadii", "5 8 12.5"]] call RW_fnc_parseList) apply { parseNumber _x } select { _x > 0 };
    if (_radii isEqualTo []) then {
        ["Map Index has no valid flat area scan radii, so it uses 5 8 12.5."] call RW_fnc_warn;
        _radii = [5, 8, 12.5];
    };
    _jobs pushBack ["flatAreas", RW_fnc_faScan, [
        _radii,
        (_logic getVariable ["FlatMaxHeightDiff", 1]) max 0,
        _logic getVariable ["FlatMaxSlope", 8],
        (_logic getVariable ["FlatScanStep", 20]) max 5,
        _draw,
        _logic getVariable ["FlatSiteSpacing", 50]
    ], "%1 sites kept from %3 passing spots of %2 tested"];
};

[_jobs] spawn {
    params ["_jobs"];

    private _fnc_report = {
        private _message = "RW Map Index: " + _this;
        diag_log _message;
        hint _message;
        systemChat _message;
    };

    private _start = diag_tickTime;
    private _sections = [];
    {
        _x params ["_name", "_fnc", "_args", "_countText"];
        private _step = _forEachIndex + 1;
        private _sectionStart = diag_tickTime;
        private _result = _args call _fnc;
        _sections pushBack [_name, _result select 0];
        (format ["%1 (%2 / %3) done: %4 (%5 characters, %6 s).",
            _name, _step, count _jobs,
            format ([_countText] + (_result select [1])),
            count (_result select 0), round (diag_tickTime - _sectionStart)]) call _fnc_report;
    } forEach _jobs;

    private _text = [_sections] call RW_fnc_miBundle;
    copyToClipboard _text;
    // The RW Test unattended runner (-Mode mapindex) reads the text from here and logs it, so it needs no clipboard.
    missionNamespace setVariable ["RW_mapIndex_text", _text];
    (format ["copied %1 to the clipboard (%2 characters, %3 s). Paste them into a .txt file.",
        (_sections apply { _x select 0 }) joinString ", ", count _text, round (diag_tickTime - _start)]) call _fnc_report;
};

true
