/*
    Reports how the terrain represents water at one position, so a map's rivers, canals and ponds can be checked
    before trusting a map scan on it. A map scan only finds water below sea level; ponds above sea level need a
    different test, and these readings show which one a map uses.
    Returns [summary, details]: summary is one line for the screen, details are lines for the RPT log.
*/
params [["_pos", [], [[]]], ["_radius", 30, [0]]];

_pos params ["_px", "_py"];
private _ground = [_px, _py, 0];
private _height = getTerrainHeightASL _ground;
private _water = surfaceIsWater _ground;

private _terrainObjects = nearestTerrainObjects [_ground, [], _radius, true, true];
// Mission-placed objects are listed separately because a pond can be an editor object rather than part of the terrain.
private _missionObjects = (nearestObjects [_ground, [], _radius]) select { !(_x in _terrainObjects) && {!(_x isKindOf "Logic")} };

private _fnc_describe = {
    format ["%1 | model %2 | %3 m | z ASL %4", typeOf _this, (getModelInfo _this) select 0, round (_this distance2D _ground), (round (((getPosASL _this) select 2) * 100)) / 100]
};

private _pondModels = (_terrainObjects + _missionObjects) select { (toLower ((getModelInfo _x) select 0)) find "pond" >= 0 };

private _details = [
    format ["position %1 (%2)", [round _px, round _py], [_ground] call RW_fnc_posToGrid],
    format ["surfaceIsWater %1, terrain height %2 m ASL", _water, (round (_height * 100)) / 100],
    format ["getTerrainInfo %1", getTerrainInfo]
];
{ _details pushBack ("terrain object: " + (_x call _fnc_describe)) } forEach _terrainObjects;
{ _details pushBack ("mission object: " + (_x call _fnc_describe)) } forEach _missionObjects;

private _summary = format [
    "probe at %1: surfaceIsWater %2, terrain height %3 m ASL, %4 terrain and %5 mission objects within %6 m%7. Details are in the RPT log.",
    [_ground] call RW_fnc_posToGrid, _water, (round (_height * 100)) / 100,
    count _terrainObjects, count _missionObjects, _radius,
    ["", format [", %1 with a pond model", count _pondModels]] select (_pondModels isNotEqualTo [])
];

[_summary, _details]
