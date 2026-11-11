/*
    Returns the road segment of an allowed type nearest to a position, or objNull when none is within the radius.
    Server only.
*/
params [["_pos", [], [[]]], ["_types", [], [[]]], ["_radius", 100, [0]]];

private _best = objNull;
private _bestDistance = 1e9;
{
    if ((([_x] call RW_fnc_rnInfo) select 1) in _types) then {
        private _distance = _pos distance2D _x;
        if (_distance < _bestDistance) then {
            _bestDistance = _distance;
            _best = _x;
        };
    };
} forEach (_pos nearRoads _radius);

_best
