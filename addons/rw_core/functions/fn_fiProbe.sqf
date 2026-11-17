/*
    Reports the ground surface at one position and the surfaces around it, including whether the scan would
    treat each one as a field. The names in the RPT log are what a map scan's surface list expects.
    Returns [summary, details].
*/
params [["_pos", [], [[]]], ["_keywords", [], [[]]], ["_explicit", [], [[]]], ["_radius", 40, [0]]];

private _ground = [_pos select 0, _pos select 1, 0];

private _fnc_read = {
    private _raw = surfaceType _this;
    private _name = toLower _raw;
    if (count _name > 0 && {_name select [0, 1] isEqualTo "#"}) then {
        _raw = _raw select [1];
        _name = _name select [1];
    };
    private _files = getArray (configFile >> "CfgSurfaceCharacters" >> getText (configFile >> "CfgSurfaces" >> _raw >> "character") >> "files");
    private _matched = [_name, _files apply { toLower _x }, _keywords, _explicit] call RW_fnc_fiMatch;
    [_raw, _name, _files, _matched]
};

private _here = _ground call _fnc_read;
private _height = getTerrainHeightASL _ground;
private _details = [
    format ["position %1 (%2)", [round (_ground select 0), round (_ground select 1)], [_ground] call RW_fnc_posToGrid],
    format ["surface %1, matched %2", _here select 0, _here select 3],
    format ["surfaceIsWater %1, terrain height %2 m ASL", surfaceIsWater _ground, (round (_height * 100)) / 100],
    format ["clutter %1", (_here select 2) select [0, 8]]
];

// A short grid shows the surfaces a field is made of, which a single point at the module can miss.
private _seen = createHashMap;
private _step = 10;
private _reach = floor (_radius / _step);
for "_gy" from -_reach to _reach do {
    for "_gx" from -_reach to _reach do {
        private _at = [(_ground select 0) + _gx * _step, (_ground select 1) + _gy * _step, 0];
        private _read = _at call _fnc_read;
        private _key = _read select 1;
        if !(_key in _seen) then {
            _seen set [_key, true];
            _details pushBack format ["nearby surface %1, matched %2", _read select 0, _read select 3];
        };
    };
};

private _summary = format [
    "probe at %1: surface %2, matched %3, %4 distinct surfaces within %5 m. Details are in the RPT log.",
    [_ground] call RW_fnc_posToGrid, _here select 0, _here select 3, count _seen, _radius
];

[_summary, _details]
