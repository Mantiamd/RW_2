/*
    Returns the road segments connected to a segment, of every type; callers filter by the types they allow.
    Cached. Server only.

    The export and every route use this, so the third-party app and the in-game modules always agree on
    which roads connect.
*/
params [["_road", objNull, [objNull]]];

private _cache = missionNamespace getVariable "RW_rn_neighbors";
if (isNil "_cache") then {
    _cache = createHashMap;
    RW_rn_neighbors = _cache;
};

private _key = str _road;
private _neighbors = _cache get _key;
if (!isNil "_neighbors") exitWith { _neighbors };

_neighbors = (roadsConnectedTo [_road, true]) select { _x isNotEqualTo _road };

// Terrains often leave segments unlinked at junctions, bridges and type changes even though their ends
// touch, so segments whose ends lie within a few metres of this one's ends also count as connected.
private _stitchDistance = 8;
([_road] call RW_fnc_rnInfo) params ["", "", "", "", "", "", "_beg", "_end"];
{
    private _endPoint = _x;
    {
        if (_x isNotEqualTo _road && {!(_x in _neighbors)}) then {
            ([_x] call RW_fnc_rnInfo) params ["", "", "", "", "", "", "_otherBeg", "_otherEnd"];
            if ((_endPoint distance2D _otherBeg) < _stitchDistance || {(_endPoint distance2D _otherEnd) < _stitchDistance}) then {
                _neighbors pushBack _x;
            };
        };
    } forEach (_endPoint nearRoads 30);
} forEach [_beg, _end];

_cache set [_key, _neighbors];
_neighbors
