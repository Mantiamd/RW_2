/*
    Returns the test catalog as a list of [key, title, entries] categories, where each entry is a hashmap
    (key, title, auto, movable, props, checks, instruction or module). Loaded once per machine and cached.
    The file is pure data read with parseSimpleArray and never executed.
*/
if (!isNil "RWT_catalog") exitWith { RWT_catalog };

private _parsed = parseSimpleArray loadFile "rwt\catalog.txt";
if (isNil "_parsed" || {_parsed isEqualTo []}) exitWith {
    diag_log "RWT FAIL catalog: rwt\catalog.txt is missing or is not valid array text.";
    systemChat "RW Test: rwt\catalog.txt could not be read. See the RPT.";
    RWT_catalog = [];
    RWT_catalog
};

private _catalog = [];
{
    _x params [["_key", ""], ["_title", ""], ["_entries", []]];
    private _list = [];
    {
        private _entry = [_x] call RW_fnc_pairsToHashMap;
        if (isNil "_entry") then {
            diag_log format ["RWT FAIL catalog: entry %1 of category '%2' is malformed.", _forEachIndex + 1, _key];
        } else {
            _entry set ["category", _key];
            _list pushBack _entry;
        };
    } forEach _entries;
    _catalog pushBack [_key, _title, _list];
} forEach _parsed;

RWT_catalog = _catalog;
_catalog
