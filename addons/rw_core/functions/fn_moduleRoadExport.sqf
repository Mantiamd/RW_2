/*
    Server-side init for the Road Network Export module. Scans the map's roads and trails and copies the
    network to the clipboard for the third-party mission app.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

// copyToClipboard only works on the server in multiplayer, so a dedicated server has nowhere to put the text.
// The terrain data is the same everywhere, so single player or a hosted session gives the same result.
if (isDedicated) exitWith {
    ["Road Network Export only works in single player or a player-hosted session, so it was skipped."] call RW_fnc_warn;
    true
};

private _typeText = _logic getVariable ["ExportTypes", "trail, track, road, mainroad, hidden"];
private _types = [[_typeText] call RW_fnc_parseList, "Road Network Export"] call RW_fnc_rnParseTypes;
if (_types isEqualTo []) then {
    ["Road Network Export has no valid road types, so it exports all of them."] call RW_fnc_warn;
    _types = ["TRAIL", "TRACK", "ROAD", "MAIN ROAD", "HIDE"];
};

private _tolerance = (_logic getVariable ["SimplifyTolerance", 5]) max 0;
private _debug = _logic getVariable ["DebugMarkers", false];

[_types, _tolerance, _debug] spawn {
    params ["_types", "_tolerance", "_debug"];

    private _start = diag_tickTime;
    ([_types, _tolerance, _debug] call RW_fnc_rnExportBuild) params ["_text", "_nodeCount", "_lineCount", "_segmentCount"];
    copyToClipboard _text;

    private _message = format [
        "RW Road Export: %1 lines and %2 nodes from %3 segments copied to the clipboard (%4 characters, %5 s). Paste them into a .txt file.",
        _lineCount, _nodeCount, _segmentCount, count _text, round (diag_tickTime - _start)
    ];
    diag_log _message;
    hint _message;
    systemChat _message;
};

true
