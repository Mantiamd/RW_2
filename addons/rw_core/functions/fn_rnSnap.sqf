/*
    Returns the road segment of an allowed type nearest to a position, or objNull when none is within the radius.
    A segment inside a Home Base exclusion area is passed over unless _allowBase is true (Mounted QRF, which may
    follow players into a base). Server only.
*/
params [["_pos", [], [[]]], ["_types", [], [[]]], ["_radius", 100, [0]], ["_allowBase", false, [false]]];

private _best = objNull;
private _bestDistance = 1e9;
{
    private _info = [_x] call RW_fnc_rnInfo;
    if ((_info select 1) in _types && {_allowBase || {[_info select 5] call RW_fnc_hbOutside}}) then {
        private _distance = _pos distance2D _x;
        if (_distance < _bestDistance) then {
            _bestDistance = _distance;
            _best = _x;
        };
    };
} forEach (_pos nearRoads _radius);

_best
