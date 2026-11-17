/*
    Reports the buildings near one position: model, type, indoor positions and the role the scan would give them.
    Use it on a new map before trusting the role keywords in a full scan.
    Returns [summary, details]: summary is one line for the screen, details are lines for the RPT log.
*/
params [["_pos", [], [[]]], ["_types", [], [[]]], ["_radius", 80, [0]]];

private _ground = [_pos select 0, _pos select 1, 0];
private _buildings = nearestTerrainObjects [_ground, _types, _radius max 1, false, true];

private _fnc_roofed = {
    private _positions = _this buildingPos -1;
    private _roofed = 0;
    {
        private _above = AGLtoASL _x;
        // A roof above the position is what makes it a place to sleep. Outdoor spots on a porch fail this.
        if (lineIntersects [_above vectorAdd [0, 0, 0.4], _above vectorAdd [0, 0, 12]]) then {
            _roofed = _roofed + 1;
        };
    } forEach _positions;
    [count _positions, _roofed]
};

private _details = [format ["position %1 (%2), radius %3 m, types %4", [round (_ground select 0), round (_ground select 1)], [_ground] call RW_fnc_posToGrid, _radius, _types]];
{
    private _info = getModelInfo _x;
    private _model = if (count _info > 1) then { _info select 1 } else { "" };
    if (_model isEqualTo "" && {count _info > 0}) then { _model = _info select 0 };
    (_x call _fnc_roofed) params ["_positions", "_roofed"];
    _details pushBack format [
        "%1 | type %2 | model %3 | positions %4 | roofed %5 | role %6",
        [getPosATL _x] call RW_fnc_posToGrid, typeOf _x, _model, _positions, _roofed, [_model, _roofed] call RW_fnc_biRole
    ];
} forEach _buildings;

private _summary = format [
    "probe at %1: %2 buildings within %3 m. Details are in the RPT log.",
    [_ground] call RW_fnc_posToGrid, count _buildings, _radius
];

[_summary, _details]
