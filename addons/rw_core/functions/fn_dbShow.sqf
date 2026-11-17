/*
    Viewer client: replaces the debug markers shown for _owner with _markers, in the format described in
    RW_fnc_dbDraw. An empty _owner clears every debug marker, for turning the view off.
*/
params [["_owner", "", [""]], ["_markers", [], [[]]]];

if (!hasInterface) exitWith {};

if (isNil "RW_debug_shown") then { RW_debug_shown = createHashMap };

private _owners = [[_owner], keys RW_debug_shown] select (_owner isEqualTo "");
{
    { deleteMarkerLocal _x } forEach (RW_debug_shown getOrDefault [_x, []]);
    RW_debug_shown deleteAt _x;
} forEach _owners;

if (_owner isEqualTo "") exitWith {};

private _names = [];
{
    _x params [["_shape", "", [""]], ["_where", [], [[]]]];
    private _marker = createMarkerLocal [format ["RW_debug_%1_%2", _owner, _forEachIndex], [0, 0]];

    switch (_shape) do {
        case "icon": {
            _x params ["", "", ["_type", "mil_dot", [""]], ["_color", "ColorBlack", [""]], ["_text", "", [""]], ["_dir", 0, [0]], ["_size", 1, [0]]];
            _marker setMarkerPosLocal _where;
            _marker setMarkerTypeLocal _type;
            _marker setMarkerColorLocal _color;
            _marker setMarkerTextLocal _text;
            _marker setMarkerDirLocal _dir;
            _marker setMarkerSizeLocal [_size, _size];
        };
        case "circle": {
            _x params ["", "", ["_radius", 10, [0]], ["_color", "ColorBlack", [""]]];
            _marker setMarkerPosLocal _where;
            _marker setMarkerShapeLocal "ELLIPSE";
            _marker setMarkerBrushLocal "Border";
            _marker setMarkerColorLocal _color;
            _marker setMarkerSizeLocal [_radius, _radius];
        };
        case "line": {
            _x params ["", "", ["_color", "ColorBlack", [""]]];
            // A polyline needs at least two points.
            if (count _where >= 2) then {
                private _path = [];
                { _path append [_x select 0, _x select 1] } forEach _where;
                _marker setMarkerShapeLocal "POLYLINE";
                _marker setMarkerPolylineLocal _path;
                _marker setMarkerColorLocal _color;
            };
        };
    };

    _names pushBack _marker;
} forEach _markers;

RW_debug_shown set [_owner, _names];
