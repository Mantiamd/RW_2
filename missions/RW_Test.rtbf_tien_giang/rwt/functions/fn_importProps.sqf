/*
    Server, preInit, import mode only: creates the objects an import file names that a mission maker would place in
    Eden (test_all's test_intel, test_arsenal, test_spectator, test_slick1-3, test_civ1-3), so its instructions find
    them. The catalog's props (rwt\catalog.txt "props") give each name its class, offset and direction. A catalog
    spawn renames them per run (fn_spawn.sqf), but in import mode Campaign Core loads rw_import.txt itself, at module
    init, before initServer.sqf runs, so they are made here under the exact name the import uses.
    Each is placed around the grid of the import instruction that names it, as fn_props.sqf does for a catalog spawn.
    Logs "RWT import props: ..." per object. Without rwt\autorun.txt starting with "import", nothing runs.
*/
if (!isServer) exitWith {};
if (!fileExists "rwt\autorun.txt" || {(loadFile "rwt\autorun.txt") find "import" != 0}) exitWith {};
if (!fileExists "rw_import.txt") exitWith {};

private _import = parseSimpleArray loadFile "rw_import.txt";
if (isNil "_import" || {!(_import isEqualType [])}) exitWith {};
private _instructions = [];
{
    if (_x isEqualType [] && {count _x >= 2} && {(_x select 0) isEqualTo "instructions"}) exitWith { _instructions = _x select 1 };
} forEach _import;
if !(_instructions isEqualType []) exitWith {};

// Catalog name -> [entry, prop].
private _byToken = createHashMap;
{
    {
        private _entry = _x;
        {
            if (_x isEqualType [] && {count _x >= 2}) then { _byToken set [_x select 0, [_entry, _x]] };
        } forEach (_entry getOrDefault ["props", []]);
    } forEach (_x select 2);
} forEach (call RWT_fnc_catalog);
if (count _byToken == 0) exitWith {};

private _made = createHashMap;
{
    private _text = str _x;
    private _pairs = _x;
    {
        private _token = _x;
        if (!(_token in _made) && {_text find (str _token) >= 0} && {isNull (missionNamespace getVariable [_token, objNull])}) then {
            (_byToken get _token) params ["_entry", "_prop"];
            private _anchor = [createHashMapFromArray [["instruction", _pairs]]] call RWT_fnc_sitePos;
            if (_anchor isEqualTo []) then {
                diag_log format ["RWT import props: '%1' not made, the instruction that names it has no grid.", _token];
            } else {
                private _one = createHashMapFromArray [["key", _entry get "key"], ["props", [_prop]]];
                private _names = [_one, _anchor, "import"] call RWT_fnc_props;
                private _object = missionNamespace getVariable [_names getOrDefault [_token, ""], objNull];
                if (!isNull _object) then {
                    _object setVehicleVarName _token;
                    missionNamespace setVariable [_token, _object, true];
                    _made set [_token, true];
                    diag_log format ["RWT import props: '%1' (%2) made at grid %3.", _token, typeOf _object, [getPosATL _object] call RW_fnc_posToGrid];
                };
            };
        };
    } forEach (keys _byToken);
} forEach (_instructions select { _x isEqualType [] });
