/*
    Probe for tools\test-run.ps1 -Mode probe -World rtbf_oscar_eight: why Wiretap 'wiretap_4_1' (Oscar Eight 08001144,
    default road types main road, road, track, hidden; snap radius 100 m) found "no road of its allowed types within
    100 m" in rwbm_20261126_072656_c4. The map index puts the nearest HIDE line 167 m away and lists no TRAIL lines.
    Logs every road segment within 300 m of the grid by RW type (RW_fnc_rnInfo), with distance and whether it is a
    pedestrian trail, and the nearest of each type.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _centre = ["08001144"] call RW_fnc_gridToPos;
format ["grid 08001144 at %1, surface %2, water %3", _centre apply { round _x }, surfaceType _centre, surfaceIsWater _centre] call _log;
{
    private _r = _x;
    private _roads = _centre nearRoads _r;
    private _byType = createHashMap;
    {
        private _info = [_x] call RW_fnc_rnInfo;
        private _type = _info select 1;
        private _d = _x distance2D _centre;
        private _prev = _byType getOrDefault [_type, [0, 1e9]];
        _byType set [_type, [(_prev select 0) + 1, (_prev select 1) min _d]];
    } forEach _roads;
    format ["within %1 m: %2 segments; by RW type [count, nearest m]: %3", _r, count _roads,
        (keys _byType) apply { [_x, (_byType get _x) select 0, round ((_byType get _x) select 1)] }] call _log;
} forEach [100, 200, 300, 600];
private _near = (_centre nearRoads 300) apply { [_x distance2D _centre, _x] };
_near sort true;
{
    _x params ["_d", "_road"];
    private _ri = getRoadInfo _road;
    format ["segment %1 m: RW %2, getRoadInfo type %3, width %4, pedestrian %5, texture %6", round _d, ([_road] call RW_fnc_rnInfo) select 1,
        _ri select 0, _ri select 1, _ri select 2, _ri select 3] call _log;
} forEach (_near select [0, 8]);
