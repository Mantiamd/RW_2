/*
    Probe for tools\test-run.ps1 -Mode probe -World <map>: the Map Index field scan alone, with the Map Index module's
    default field settings (RW_fnc_fiScan: step 20, minimum 4 cells, height difference 2, water depth 1, the default
    keywords). Much faster than a whole Map Index run, for refreshing just the fields section of an index file.
    Logs a summary, then the fields export text in 900-character pieces:
      RWT PROBE fields begin <characters>
      RWT PROBE fields part <n> <text>
      RWT PROBE fields end
    Join the parts in order to get the "fields" section's value. Runs scheduled on the server.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _keywords = ["rice", "paddy", "crop", "wheat", "corn", "maize", "plantation"];
private _t0 = diag_tickTime;
([20, 4, 2, 1, _keywords, [], false] call RW_fnc_fiScan) params ["_text", "_fieldCount", "_cellCount"];
format ["world %1: %2 fields from %3 cells in %4 s", worldName, _fieldCount, _cellCount, round (diag_tickTime - _t0)] call _log;

// Field area by surface, and the detection used, read back from the export.
private _parsed = parseSimpleArray _text;
private _header = createHashMapFromArray ((_parsed select 0) select 1);
private _fields = (_parsed select 1) select 1;
private _bySurface = createHashMap;
{
    private _f = createHashMapFromArray _x;
    private _s = _f get "surface";
    _bySurface set [_s, (_bySurface getOrDefault [_s, 0]) + (_f get "area")];
} forEach _fields;
private _total = 0;
{ _total = _total + _y } forEach _bySurface;
format ["detection %1, surfaces %2, field area %3 km2 (%4 pct of the map), by surface %5", _header get "detection", _header get "surfaces",
    (_total / 1e6) toFixed 2, ((_total / (worldSize * worldSize)) * 100) toFixed 1, _bySurface toArray false] call _log;

private _codes = toArray _text;
format ["fields begin %1", (count _codes) toFixed 0] call _log;
for "_p" from 0 to (ceil (count _codes / 900) - 1) do {
    format ["fields part %1 %2", _p + 1, toString (_codes select [_p * 900, 900])] call _log;
};
"fields end" call _log;
"done" call _log;
