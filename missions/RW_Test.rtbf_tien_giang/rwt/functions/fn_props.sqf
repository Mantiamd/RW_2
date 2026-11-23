/*
    Server: creates the objects an entry's instruction refers to by name (arsenal box, slicks, civilians) around
    _anchor and returns a hashmap from each catalog name to the unique name given to it for this run.
    A prop is [name, class, [dx, dy], direction] with an optional fifth value, the side, for men.
*/
params [["_entry", createHashMap, [createHashMap]], ["_anchor", [], [[]]], ["_suffix", "", [""]]];

private _names = createHashMap;
if (_anchor isEqualTo []) exitWith { _names };

{
    _x params [["_token", "", [""]], ["_class", "", [""]], ["_offset", [0, 0], [[]]], ["_dir", 0, [0]], ["_sideName", "civilian", [""]]];

    private _pos = [(_anchor select 0) + (_offset param [0, 0]), (_anchor select 1) + (_offset param [1, 0]), 0];
    private _object = objNull;

    // Boats need water at least 1 m deep, so search outward in rings until one is found (up to 300 m).
    if (_class isKindOf "Ship" && {!surfaceIsWater _pos || {getTerrainHeightASL _pos > -1}}) then {
        private _start = +_pos;
        private _found = false;
        for "_radius" from 10 to 300 step 10 do {
            for "_angle" from 0 to 345 step 15 do {
                private _test = _start getPos [_radius, _angle];
                if (surfaceIsWater _test && {getTerrainHeightASL _test < -1}) exitWith { _pos = _test; _found = true };
            };
            if (_found) exitWith {};
        };
        if (!_found) then {
            diag_log format ["RWT FAIL props: no water within 300 m of grid %1 for '%2' (%3).", [_start] call RW_fnc_posToGrid, _token, _entry get "key"];
        };
    };

    if (_class isKindOf "CAManBase") then {
        private _side = ["east", "west", "independent", "civilian"] find toLower _sideName;
        private _group = createGroup [[east, west, independent, civilian] param [_side, civilian], true];
        _object = _group createUnit [_class, _pos, [], 0, "CAN_COLLIDE"];
    } else {
        // Vehicles may shift to the nearest clear spot; small props stay exactly where the catalog puts them.
        private _mode = ["CAN_COLLIDE", "NONE"] select (_class isKindOf "AllVehicles");
        _object = createVehicle [_class, _pos, [], 0, _mode];
    };

    if (isNull _object) then {
        diag_log format ["RWT FAIL props: '%1' (%2) could not be created for %3.", _token, _class, _entry get "key"];
    } else {
        _object setDir _dir;
        private _name = format ["rwt_%1_%2", _token, _suffix];
        _object setVehicleVarName _name;
        missionNamespace setVariable [_name, _object, true];
        _names set [_token, _name];
    };
} forEach (_entry getOrDefault ["props", []]);

_names
