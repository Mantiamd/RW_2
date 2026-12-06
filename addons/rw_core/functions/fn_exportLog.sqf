/*
    Writes the mission export to the server's RPT, so the backend can read the results from the log file instead
    of a pasted #rwexport. _source says why it was written: "admin" (#rwexport), "auto" (RW_fnc_exportAuto after a
    change or on the refresh interval), "leave" (a player left) or "end" (mission end). Builds the export unless _export is given.
    Returns the export array. Server only.

    Each copy is one block of lines:
        RW EXPORT begin <n> <source> <cycle> <lines> <chars> <campaignId>
        RW EXPORT line <n> <i> <text>
        RW EXPORT end <n> <chars>
    <n> counts the copies written this mission, from 1. The campaign ID comes last because it may contain spaces.
    <text> is up to 900 characters of the export; joined in order, the lines are the same text #rwexport shows.
    A block without its end line was cut off (crash or shutdown) and must be skipped. The newest complete block for
    the campaign and cycle is the one to read, whatever its source: every copy is built fresh.
*/
params [["_source", "auto", [""]], ["_export", [], [[]]]];

if (!isServer) exitWith { [] };

if (_export isEqualTo []) then { _export = [] call RW_fnc_exportBuild };

// Unscheduled, so two copies written at once never interleave their lines.
isNil {
    RW_core_exportCount = (missionNamespace getVariable ["RW_core_exportCount", 0]) + 1;
    RW_core_exportWrittenAt = diag_tickTime;

    private _n = RW_core_exportCount toFixed 0;
    // Chunked by character (toArray), so a multi-byte letter is never cut in half.
    private _codes = toArray (str _export);
    private _chars = (count _codes) toFixed 0;
    private _parts = (ceil ((count _codes) / 900)) max 1;
    // toFixed keeps large counts out of scientific notation, which a reader could not parse.
    diag_log text format ["RW EXPORT begin %1 %2 %3 %4 %5 %6", _n, _source,
        (missionNamespace getVariable ["RW_core_cycle", -1]) toFixed 0, _parts toFixed 0, _chars,
        missionNamespace getVariable ["RW_core_campaignId", ""]];
    for "_p" from 0 to (_parts - 1) do {
        diag_log text ("RW EXPORT line " + _n + " " + ((_p + 1) toFixed 0) + " " + toString (_codes select [_p * 900, 900]));
    };
    diag_log text format ["RW EXPORT end %1 %2", _n, _chars];
};

_export
