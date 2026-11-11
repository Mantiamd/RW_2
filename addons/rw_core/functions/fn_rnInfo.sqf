/*
    Returns cached data for one road segment:
    [road, type, width, isPedestrian, isBridge, center, begPos, endPos], with positions as [x, y, 0].
    Type is the getRoadInfo map type: "MAIN ROAD", "ROAD", "TRACK", "TRAIL" or "HIDE". Server only.
*/
params [["_road", objNull, [objNull]]];

// Created lazily so any module can query roads without an init step.
private _cache = missionNamespace getVariable "RW_rn_info";
if (isNil "_cache") then {
    _cache = createHashMap;
    RW_rn_info = _cache;
};

// Objects can't be hashmap keys; str of a terrain object starts with its unique terrain ID.
private _key = str _road;
private _info = _cache get _key;
if (isNil "_info") then {
    (getRoadInfo _road) params ["_type", "_width", "_pedestrian", "", "", "", "_beg", "_end", "_bridge"];
    private _center = getPosATL _road;
    _info = [
        _road, _type, _width, _pedestrian, _bridge,
        [_center select 0, _center select 1, 0],
        [_beg select 0, _beg select 1, 0],
        [_end select 0, _end select 1, 0]
    ];
    _cache set [_key, _info];
};

_info
