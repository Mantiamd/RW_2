/*
    Probe for tools\test-run.ps1 -Mode probe: a map's height range and where it has water, to explain what the
    water network scan finds there. Logs "RWT PROBE ..." lines: terrain height range on a 20 m grid, how many sampled
    spots are below sea level and how many surfaceIsWater reports, the lowest spots, and pond objects by model.
    Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _ws = worldSize;
private _step = 20;
format ["world %1 size %2 getTerrainInfo %3", worldName, _ws, getTerrainInfo] call _log;

private _min = 1e9;
private _max = -1e9;
private _below = 0;
private _water = 0;
private _samples = 0;
private _lowest = []; // [height, x, y], kept to the 10 lowest
for "_y" from 0 to _ws - 1 step _step do {
    isNil {
        for "_x" from 0 to _ws - 1 step _step do {
            private _h = getTerrainHeightASL [_x, _y];
            _samples = _samples + 1;
            _min = _min min _h;
            _max = _max max _h;
            if (_h < 0) then { _below = _below + 1 };
            if (surfaceIsWater [_x, _y]) then { _water = _water + 1 };
            if (count _lowest < 10 || {_h < ((_lowest select 9) select 0)}) then {
                _lowest pushBack [_h, _x, _y];
                _lowest sort true;
                _lowest resize ((count _lowest) min 10);
            };
        };
    };
};
format ["heights %1 samples every %2 m: min %3 m max %4 m ASL, %5 below sea level, %6 surfaceIsWater",
    _samples, _step, (round (_min * 10)) / 10, round _max, _below, _water] call _log;
{
    _x params ["_h", "_x0", "_y0"];
    format ["lowest %1 m at %2 (%3)", (round (_h * 10)) / 10, [_x0, _y0], [[_x0, _y0]] call RW_fnc_posToGrid] call _log;
} forEach _lowest;

// Ponds are objects on some maps, so their water sits above sea level.
private _ponds = createHashMap;
private _tile = 1000;
for "_tx" from 0 to (ceil (_ws / _tile)) - 1 do {
    for "_ty" from 0 to (ceil (_ws / _tile)) - 1 do {
        {
            private _model = toLower ((getModelInfo _x) select 0);
            if ((_model find "pond") >= 0 || {(_model find "water") >= 0 || {(_model find "river") >= 0}}) then {
                private _pos = getPosATL _x;
                if (floor ((_pos select 0) / _tile) == _tx && {floor ((_pos select 1) / _tile) == _ty}) then {
                    _ponds set [_model, (_ponds getOrDefault [_model, 0]) + 1];
                };
            };
        } forEach (nearestTerrainObjects [[(_tx + 0.5) * _tile, (_ty + 0.5) * _tile], [], _tile * 0.75, false, true]);
    };
    format ["progress object tile column %1 / %2", _tx + 1, ceil (_ws / _tile)] call _log;
};
format ["waterModels %1 models", count _ponds] call _log;
{ format ["waterModel %1: %2 objects", _x, _y] call _log } forEach _ponds;
