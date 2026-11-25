/*
    Probe for tools\test-run.ps1 -Mode probe: how the map represents bridges, to see why the water network export
    matches no road bridges. Logs "RWT PROBE ..." lines:
    - road segments whose getRoadInfo bridge flag is set, by road type, with sample positions;
    - terrain objects whose model or class name looks like a bridge, by model, with sample positions, whether the
      ground under them is water, and whether a road segment within 15 m of them carries the bridge flag.
    Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _ws = worldSize;
private _roadTypes = ["MAIN ROAD", "ROAD", "TRACK", "TRAIL", "HIDE"];

// ---- road segments flagged as bridges
private _roads = nearestTerrainObjects [[_ws / 2, _ws / 2], _roadTypes, _ws * 0.75, false, true];
private _flagged = _roads select { (getRoadInfo _x) select 8 };
format ["roads %1 segments, %2 with the bridge flag", count _roads, count _flagged] call _log;
private _byType = createHashMap;
{
    private _type = (getRoadInfo _x) select 0;
    _byType set [_type, (_byType getOrDefault [_type, 0]) + 1];
} forEach _flagged;
{ format ["roadBridge type %1: %2", _x, _y] call _log } forEach _byType;
{
    private _pos = getPosATL _x;
    format ["roadBridge sample %1 at %2 (%3) model %4 water under %5", (getRoadInfo _x) select 0, [round (_pos select 0), round (_pos select 1)],
        [_pos] call RW_fnc_posToGrid, (getModelInfo _x) select 0, surfaceIsWater _pos] call _log;
} forEach (_flagged select [0, 15]);

// ---- objects that look like bridges, scanned in 1 km tiles so no single object list gets huge
private _keywords = ["bridge", "most", "pont", "cau_", "_cau"];
private _models = createHashMap; // model -> [count, samples]
private _tile = 1000;
for "_tx" from 0 to (ceil (_ws / _tile)) - 1 do {
    for "_ty" from 0 to (ceil (_ws / _tile)) - 1 do {
        private _center = [(_tx + 0.5) * _tile, (_ty + 0.5) * _tile, 0];
        {
            private _model = toLower ((getModelInfo _x) select 0);
            private _class = toLower (typeOf _x);
            if (_keywords findIf { (_model find _x) >= 0 || {(_class find _x) >= 0} } != -1) then {
                private _pos = getPosATL _x;
                // Each object is listed once: only by the tile that holds its position.
                if (floor ((_pos select 0) / _tile) == _tx && {floor ((_pos select 1) / _tile) == _ty}) then {
                    private _entry = _models getOrDefault [_model, [0, []]];
                    _entry set [0, (_entry select 0) + 1];
                    if (count (_entry select 1) < 5) then {
                        private _nearFlag = ((_pos nearRoads 15) findIf { (getRoadInfo _x) select 8 }) != -1;
                        private _nearRoad = (_pos nearRoads 15) isNotEqualTo [];
                        (_entry select 1) pushBack format ["%1 (%2) class %3 water under %4 road within 15 m %5 flagged road within 15 m %6 size %7",
                            [round (_pos select 0), round (_pos select 1)], [_pos] call RW_fnc_posToGrid, typeOf _x,
                            surfaceIsWater _pos, _nearRoad, _nearFlag, round ((boundingBoxReal _x) select 2)];
                    };
                    _models set [_model, _entry];
                };
            };
        } forEach (nearestTerrainObjects [_center, [], _tile * 0.75, false, true]);
    };
    format ["progress tile column %1 / %2", _tx + 1, ceil (_ws / _tile)] call _log;
};
format ["bridgeModels %1 models", count _models] call _log;
{
    _y params ["_count", "_samples"];
    format ["bridgeModel %1: %2 objects", _x, _count] call _log;
    { ("bridgeModel   sample " + _x) call _log } forEach _samples;
} forEach _models;
