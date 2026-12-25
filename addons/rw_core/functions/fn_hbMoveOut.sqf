/*
    Moves an instruction's own position out of a Home Base's exclusion area. Server only.

    Returns _pos unchanged when it is outside every base (RW_fnc_hbOutside with _margin). Otherwise it searches
    outward from the base that holds it, in rings 25 m apart starting at the area's edge plus _margin, trying the
    bearing from the base centre through _pos first and then bearings further round, and takes the first spot of
    the right kind that is outside every base:
      "ground" - dry land
      "road"   - the nearest road segment within 50 m of the ring point (its position); with _types given, only
                 segments of those types (RW_fnc_rnInfo's names), so a trail patrol does not end up on a highway
      "water"  - water
    The move is warned about in chat with the instruction's label, base and distance, and logged to the RPT with
    the old and new grid. The new spot is what the instruction then uses and reports. Returns [] when nothing suitable is found within 1 km of the area's edge, so
    the caller skips the instruction; that is warned about too.
*/
params [["_pos", [], [[]]], ["_kind", "ground", [""]], ["_margin", 0, [0]], ["_label", "", [""]], ["_types", [], [[]]]];

if (_pos isEqualTo [] || {[_pos, _margin] call RW_fnc_hbOutside}) exitWith { _pos };

private _areas = missionNamespace getVariable ["RW_hb_areas", []];
private _index = _areas findIf {
    _x params ["", "_centre", "", "_radius"];
    _radius > 0 && {(_pos distance2D _centre) <= _radius + _margin}
};
(_areas select _index) params ["_baseId", "_centre", "", "_radius"];

private _start = if ((_pos distance2D _centre) < 1) then { random 360 } else { _centre getDir _pos };
private _bearings = [0];
for "_a" from 15 to 180 step 15 do { _bearings append [_a, -_a] };

private _fnc_fits = {
    params ["_try"];
    switch (_kind) do {
        case "road": {
            private _result = [];
            private _roads = _try nearRoads 50;
            if (_types isNotEqualTo []) then { _roads = _roads select { (([_x] call RW_fnc_rnInfo) select 1) in _types } };
            if (_roads isNotEqualTo []) then {
                private _at = getPosATL (([_roads, [], { _x distance2D _try }, "ASCEND"] call BIS_fnc_sortBy) select 0);
                if ([_at, _margin] call RW_fnc_hbOutside) then { _result = [_at select 0, _at select 1, 0] };
            };
            _result
        };
        case "water": { if (surfaceIsWater _try) then { _try } else { [] } };
        default { if (surfaceIsWater _try) then { [] } else { _try } };
    }
};

private _found = [];
for "_out" from 0 to 1000 step 25 do {
    {
        private _try = _centre getPos [_radius + _margin + 5 + _out, _start + _x];
        _try set [2, 0];
        private _spot = if ([_try, _margin] call RW_fnc_hbOutside) then { [_try] call _fnc_fits } else { [] };
        if (_spot isNotEqualTo []) exitWith { _found = _spot };
    } forEach _bearings;
    if (_found isNotEqualTo []) exitWith {};
};

if (_found isEqualTo []) exitWith {
    [format ["%1 is inside Home Base '%2' and no %3 spot outside it was found within 1 km, so it was skipped.", _label, _baseId, _kind]] call RW_fnc_warn;
    []
};

// Chat reaches every player, so it carries no grid: the new spot of an objective is not given away. The RPT and
// RW_hb_moved (label -> [old position, new position, base id]) keep it, and the instruction's result reports it.
[format ["%1 was inside Home Base '%2', so it was moved %3 m outside it.", _label, _baseId, round (_pos distance2D _found)]] call RW_fnc_warn;
diag_log format ["RW Home Base '%1': %2 moved from grid %3 to grid %4.", _baseId, _label, [_pos] call RW_fnc_posToGrid, [_found] call RW_fnc_posToGrid];
if (isNil "RW_hb_moved") then { RW_hb_moved = createHashMap };
RW_hb_moved set [_label, [_pos, _found, _baseId]];
_found
