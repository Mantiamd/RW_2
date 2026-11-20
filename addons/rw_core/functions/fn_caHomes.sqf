/*
    Finds the homes inside a village radius. Returns a list of hashmaps with the "building" and its "positions"
    (AGL, usable as ATL), the places a civilian can sleep.

    Which building is a home is the Building Index's: RW_fnc_biRole decides from the model path and how many
    positions are roofed, and a position is roofed when something covers it within 12 m (copied from RW_fnc_biScan
    so the index and the mission agree on what a home is, without touching the index code).

    A roofed position is still often the porch, because the eaves cover it. A bed has to be inside: from 1 m above
    the position, eight horizontal rays go out 8 m, and at least six of them must hit this building. When none
    reach six, the most enclosed roofed positions are used, and when the building has no geometry to judge, every
    roofed position stays so the house is not left empty. Server only.
*/
params [["_pos", [], [[]]], ["_radius", 150, [0]]];

private _homes = [];
{
    private _building = _x;
    private _info = getModelInfo _building;
    private _model = if (count _info > 1) then { _info select 1 } else { "" };
    if (_model isEqualTo "" && {count _info > 0}) then { _model = _info select 0 };

    private _roofed = [];
    {
        private _above = AGLtoASL _x;
        if (lineIntersects [_above vectorAdd [0, 0, 0.4], _above vectorAdd [0, 0, 12]]) then { _roofed pushBack _x };
    } forEach (_building buildingPos -1);

    if (([_model, count _roofed] call RW_fnc_biRole) isNotEqualTo "home") then { continue };

    private _scored = [];
    {
        private _bed = _x;
        private _from = (AGLtoASL _bed) vectorAdd [0, 0, 1];
        private _hits = 0;
        for "_i" from 0 to 7 do {
            private _angle = _i * 45;
            private _end = _from vectorAdd [8 * (sin _angle), 8 * (cos _angle), 0];
            private _surfaces = lineIntersectsSurfaces [_from, _end, objNull, objNull, true, 1, "GEOM", "NONE"];
            if (_surfaces isEqualTo []) then { continue };
            private _row = _surfaces select 0;
            private _hit = _row select 2;
            private _parent = _row select 3;
            if (_hit == _building || {_parent == _building} || {!isNull _hit && {(objectParent _hit) == _building}}) then {
                _hits = _hits + 1;
            };
        };
        _scored pushBack [_hits, _bed];
    } forEach _roofed;

    private _beds = (_scored select { (_x select 0) >= 6 }) apply { _x select 1 };
    if (_beds isEqualTo []) then {
        private _best = 0;
        { if ((_x select 0) > _best) then { _best = _x select 0 } } forEach _scored;
        _beds = if (_best <= 0) then {
            _roofed
        } else {
            (_scored select { (_x select 0) == _best }) apply { _x select 1 }
        };
    };

    _homes pushBack createHashMapFromArray [["building", _building], ["positions", _beds]];
} forEach (nearestTerrainObjects [_pos, ["HOUSE", "BUILDING"], _radius, false, true]);

_homes
