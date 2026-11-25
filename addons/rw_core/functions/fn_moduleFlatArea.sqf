/*
    Server-side init for the Flat Area Tool module. Developer tool: checks the module position, searches near it,
    or scans the whole map and copies the passing sites to the clipboard for the mission planning app.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _mode = _logic getVariable ["Mode", "scan"];

// copyToClipboard only works on the server in multiplayer, so a dedicated server has nowhere to put the text.
if (_mode isEqualTo "scan" && isDedicated) exitWith {
    ["Flat Area Tool map scan only works in single player or a player-hosted session, so it was skipped."] call RW_fnc_warn;
    true
};

private _modulePos = getPosATL _logic;
private _settings = [
    _mode,
    [_modulePos select 0, _modulePos select 1, 0],
    (_logic getVariable ["Radius", 10]) max 1,
    (_logic getVariable ["MaxHeightDiff", 1]) max 0,
    _logic getVariable ["MaxSlope", 8],
    (_logic getVariable ["SearchRadius", 300]) max 0,
    (_logic getVariable ["SearchStep", 10]) max 1,
    _logic getVariable ["ScanRadii", "5 8 12.5"],
    (_logic getVariable ["ScanStep", 20]) max 5,
    _logic getVariable ["DrawMarkers", false],
    _logic getVariable ["SiteSpacing", 50]
];

_settings spawn {
    params ["_mode", "_pos", "_radius", "_maxHeightDiff", "_maxSlope", "_searchRadius", "_searchStep", "_radiiText", "_scanStep", "_draw", "_spacing"];

    private _fnc_report = {
        private _message = "RW Flat Area: " + _this;
        diag_log _message;
        if (hasInterface) then {
            hint _message;
            systemChat _message;
        };
    };
    private _criteria = format ["max height difference %1 m, max slope %2 deg", _maxHeightDiff, [_maxSlope, "off"] select (_maxSlope <= 0)];

    switch (_mode) do {
        case "search": {
            private _start = diag_tickTime;
            private _result = [_pos, _searchRadius, _radius, _maxHeightDiff, _maxSlope, _searchStep] call RW_fnc_faSearch;
            if (_draw) then { ["RW_faSearch_area", _pos, _searchRadius, "ColorBlack", "Border"] call RW_fnc_faDraw };
            if (_result isEqualTo []) exitWith {
                (format ["search found no %1 m circle within %2 m of %3 (%4, %5 s).",
                    _radius, _searchRadius, [_pos] call RW_fnc_posToGrid, _criteria, round (diag_tickTime - _start)]) call _fnc_report;
            };
            _result params ["_bestPos", "_heightDiff", "_slope"];
            if (_draw) then { ["RW_faSearch_best", _bestPos, _radius, "ColorGreen"] call RW_fnc_faDraw };
            (format ["search found a %1 m circle at %2, %3 m from the module. Height difference %4 m, slope %5 deg (%6, %7 s).",
                _radius, [_bestPos] call RW_fnc_posToGrid, round (_bestPos distance2D _pos),
                (round (_heightDiff * 100)) / 100, (round (_slope * 10)) / 10, _criteria, round (diag_tickTime - _start)]) call _fnc_report;
        };
        case "scan": {
            private _radii = ([_radiiText] call RW_fnc_parseList) apply { parseNumber _x } select { _x > 0 };
            if (_radii isEqualTo []) then {
                ["Flat Area Tool has no valid scan radii, so it uses 5 8 12.5."] call RW_fnc_warn;
                _radii = [5, 8, 12.5];
            };
            private _start = diag_tickTime;
            ([_radii, _maxHeightDiff, _maxSlope, _scanStep, _draw, _spacing] call RW_fnc_faScan) params ["_text", "_siteCount", "_candidateCount", "_passedCount"];
            copyToClipboard _text;
            (format ["scan copied %1 sites to the clipboard, kept from %2 passing spots of %3 tested (%4 characters, %5 s). Paste them into a .txt file.",
                _siteCount, _passedCount, _candidateCount, count _text, round (diag_tickTime - _start)]) call _fnc_report;
        };
        default {
            ([_pos, _radius, _maxHeightDiff, _maxSlope] call RW_fnc_faCheck) params ["_pass", "_heightDiff", "_slope", "_reason"];
            private _color = createHashMapFromArray [["", "ColorGreen"], ["water", "ColorBlue"], ["road", "ColorOrange"]] getOrDefault [_reason, "ColorRed"];
            if (_draw) then { ["RW_faCheck", _pos, _radius, _color] call RW_fnc_faDraw };
            (format ["check of a %1 m circle at %2 %3. Height difference %4 m, slope %5 deg (%6).",
                _radius, [_pos] call RW_fnc_posToGrid, ["failed on " + _reason, "passed"] select _pass,
                (round (_heightDiff * 100)) / 100, (round (_slope * 10)) / 10, _criteria]) call _fnc_report;
        };
    };
};

true
