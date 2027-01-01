/*
    Scans the map's buildings and builds the building index export text.
    Each building keeps a stable id, its roofed positions (AGL, so a spawn can use them as ATL), a role and a size:
    width, length and height of its model in metres, before it is turned to "dir".
    Buildings within the join distance form a village, named from the nearest map location when one is close.
    Returns [text, buildingCount, villageCount]. Run scheduled on the server.
*/
params [["_types", [], [[]]], ["_join", 60, [0]], ["_draw", false, [false]]];

private _ws = worldSize;
private _fnc_progress = {
    if (hasInterface) then { hintSilent _this };
};

"RW Building Index: scanning buildings..." call _fnc_progress;
private _objects = nearestTerrainObjects [[_ws / 2, _ws / 2, 0], _types, _ws * 0.75, false, true];

private _raw = [];
{
    private _info = getModelInfo _x;
    private _model = if (count _info > 1) then { _info select 1 } else { "" };
    if (_model isEqualTo "" && {count _info > 0}) then { _model = _info select 0 };
    private _at = getPosATL _x;
    private _positions = _x buildingPos -1;
    private _homes = [];
    {
        private _above = AGLtoASL _x;
        if (lineIntersects [_above vectorAdd [0, 0, 0.4], _above vectorAdd [0, 0, 12]]) then {
            _homes pushBack [round (_x select 0), round (_x select 1), (round ((_x select 2) * 10)) / 10];
        };
    } forEach _positions;

    // [low corner, high corner, sphere diameter]. The box is the whole model, so the height takes in the stilts and
    // footings under the ground.
    private _box = boundingBoxReal _x;
    private _span = [0, 0, 0];
    if (count _box >= 2) then {
        private _low = _box select 0;
        private _high = _box select 1;
        _span = [
            round ((_high select 0) - (_low select 0)),
            round ((_high select 1) - (_low select 1)),
            (round (((_high select 2) - (_low select 2)) * 10)) / 10
        ];
    };

    // The index is only a tiebreak, so two identical models on the same spot keep a stable order.
    _raw pushBack [
        _at select 0,
        _at select 1,
        _model,
        _forEachIndex,
        round (getDir _x),
        count _positions,
        _homes,
        [_model, count _homes] call RW_fnc_biRole,
        _span
    ];

    if (_forEachIndex % 200 == 0) then {
        (format ["RW Building Index: reading building %1 / %2", _forEachIndex, count _objects]) call _fnc_progress;
    };
} forEach _objects;

// Position then model, so two buildings that share an id get the same suffix every scan.
_raw sort true;

private _seen = createHashMap;
private _buildings = [];
{
    // The fourth value is the scan order, already used as the sort tiebreak.
    _x params ["_px", "_py", "_model", "_order", "_dir", "_positionCount", "_homes", "_role", "_size"];
    private _id = [_model, [_px, _py]] call RW_fnc_biId;
    private _used = _seen getOrDefault [_id, 0];
    _seen set [_id, _used + 1];
    if (_used > 0) then { _id = format ["%1_%2", _id, _used + 1] };

    _buildings pushBack createHashMapFromArray [
        ["id", _id],
        ["pos", [round _px, round _py]],
        ["dir", _dir],
        ["model", _model],
        ["role", _role],
        ["positions", _positionCount],
        ["roofed", count _homes],
        ["homes", _homes],
        ["size", _size]
    ];
} forEach _raw;

"RW Building Index: grouping villages..." call _fnc_progress;
private _groups = [_buildings apply { _x get "pos" }, _join] call RW_fnc_biGroup;

private _villages = [];
{
    private _members = _x;
    private _villageId = _forEachIndex;
    private _sx = 0;
    private _sy = 0;
    private _homes = 0;
    {
        private _building = _buildings select _x;
        _building set ["village", _villageId];
        private _pos = _building get "pos";
        _sx = _sx + (_pos select 0);
        _sy = _sy + (_pos select 1);
        if ((_building get "role") isEqualTo "home") then { _homes = _homes + 1 };
    } forEach _members;

    private _count = count _members;
    private _center = [round (_sx / _count), round (_sy / _count)];
    private _places = nearestLocations [[_center select 0, _center select 1, 0], ["NameVillage", "NameCity", "NameCityCapital", "NameLocal"], 400];
    private _name = if (_places isEqualTo []) then { "" } else { text (_places select 0) };
    private _grid = [_center] call RW_fnc_posToGrid;

    _villages pushBack [
        ["id", _villageId],
        ["pos", _center],
        ["grid", _grid],
        ["name", _name],
        ["buildings", _count],
        ["homes", _homes]
    ];

    if (_draw && {hasInterface}) then {
        private _marker = createMarkerLocal [format ["RW_bi_%1", _villageId], _center];
        _marker setMarkerShapeLocal "ICON";
        _marker setMarkerTypeLocal "mil_dot";
        _marker setMarkerColorLocal "ColorGreen";
        _marker setMarkerTextLocal (if (_name isEqualTo "") then { _grid } else { _name });
    };
} forEach _groups;

private _rows = _buildings apply {
    [
        ["id", _x get "id"],
        ["pos", _x get "pos"],
        ["grid", [_x get "pos"] call RW_fnc_posToGrid],
        ["dir", _x get "dir"],
        ["model", _x get "model"],
        ["role", _x get "role"],
        ["positions", _x get "positions"],
        ["roofed", _x get "roofed"],
        ["homes", _x get "homes"],
        ["size", _x get "size"],
        ["village", _x getOrDefault ["village", -1]]
    ]
};

private _export = [
    ["header", [
        ["type", "buildings"],
        ["map", worldName],
        ["worldSize", _ws],
        ["types", _types],
        ["joinDistance", _join],
        ["formatVersion", 1]
    ]],
    ["buildings", _rows],
    ["villages", _villages]
];

[str _export, count _rows, count _villages]
