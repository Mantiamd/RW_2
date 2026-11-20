/*
    Lays out one Near Ambush line from the triggering player's position and direction of travel. Pure maths, no terrain.
    "front" crosses the path 50 m ahead, facing back down it. "parallel" runs along the path 20 m to _side (90 right,
    -90 left), centred 50 m ahead, facing the path. _shift moves the line that many meters further along the path
    (negative is nearer). Ambushers stand 3 m apart, centred on the line.
    Returns [centre, facing, slot positions]; positions are [x, y, 0].
*/
params [
    ["_playerPos", [0, 0, 0], [[]]],
    ["_travelDir", 0, [0]],
    ["_mode", "front", [""]],
    ["_side", 90, [0]],
    ["_count", 1, [0]],
    ["_shift", 0, [0]]
];

private _fnc_offset = {
    params ["_from", "_distance", "_dir"];
    [(_from select 0) + _distance * sin _dir, (_from select 1) + _distance * cos _dir, 0]
};

private _ahead = [_playerPos, 50 + _shift, _travelDir] call _fnc_offset;
private _center = _ahead;
private _lineDir = _travelDir + 90;
private _faceDir = _travelDir + 180;
if (_mode == "parallel") then {
    _center = [_ahead, 20, _travelDir + _side] call _fnc_offset;
    _lineDir = _travelDir;
    _faceDir = _travelDir - _side;
};
_faceDir = (_faceDir % 360 + 360) % 360;

private _slots = [];
for "_i" from 0 to (_count - 1) do {
    _slots pushBack ([_center, (_i - (_count - 1) / 2) * 3, _lineDir] call _fnc_offset);
};

[_center, _faceDir, _slots]
