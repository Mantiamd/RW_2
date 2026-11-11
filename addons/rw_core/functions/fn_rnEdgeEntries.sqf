/*
    Returns road segments of the allowed types where roads enter or leave the map: dead ends within 100 m of
    the map edge, or any edge segment when the terrain has no such dead ends. Cached per type list. Server only.
*/
params [["_types", [], [[]]]];

private _cache = missionNamespace getVariable "RW_rn_edgeEntries";
if (isNil "_cache") then {
    _cache = createHashMap;
    RW_rn_edgeEntries = _cache;
};

private _cacheKey = str _types;
private _entries = _cache get _cacheKey;
if (!isNil "_entries") exitWith { _entries };

private _ws = worldSize;
private _inset = 100;
private _fnc_edgeDistance = {
    (_this select 0) min (_this select 1) min (_ws - (_this select 0)) min (_ws - (_this select 1))
};

// Four thin strips are much cheaper than scanning the whole map.
private _found = createHashMap;
for "_d" from 0 to _ws step 200 do {
    {
        {
            private _info = [_x] call RW_fnc_rnInfo;
            if ((_info select 1) in _types && {((_info select 5) call _fnc_edgeDistance) <= _inset}) then {
                _found set [str _x, _x];
            };
        } forEach (_x nearRoads 150);
    } forEach [[_d, _inset, 0], [_d, _ws - _inset, 0], [_inset, _d, 0], [_ws - _inset, _d, 0]];
};

private _edge = values _found;
private _deadEnds = _edge select {
    private _road = _x;
    ({ (([_x] call RW_fnc_rnInfo) select 1) in _types } count ([_road] call RW_fnc_rnNeighbors)) <= 1
};
_entries = [_edge, _deadEnds] select (_deadEnds isNotEqualTo []);

_cache set [_cacheKey, _entries];
_entries
