/*
    Whether an ASL position can be stood on. A roof still counts: the check looks for a surface just below the
    point, not for terrain. Over water it has to be a pier, bridge or stilt house. Open water, mid-air and
    the inside of a vehicle do not. Used when a RON is set, and again before a
    player is moved there in case a vehicle now stands on the spot.
*/
params [["_pos", [], [[]]]];

if !(_pos isEqualType []) exitWith { false };
if (count _pos != 3) exitWith { false };
private _numbers = true;
{
    if !(_x isEqualType 0) then {
        _numbers = false;
    } else {
        if (!finite _x) then { _numbers = false };
    };
} forEach _pos;
if (!_numbers) exitWith { false };

private _agl = ASLToAGL _pos;
if (_agl # 0 < 0 || {_agl # 0 > worldSize} || {_agl # 1 < 0} || {_agl # 1 > worldSize}) exitWith { false };

// Start just above the point so a position sunk slightly into a floor still finds that floor.
private _hits = lineIntersectsSurfaces [
    _pos vectorAdd [0, 0, 0.2],
    _pos vectorAdd [0, 0, -2.5],
    objNull, objNull, true, 1, "GEOM", "NONE"
];
if (_hits isEqualTo []) exitWith { false };
// The terrain has no object, so over water that is the bed.
if (surfaceIsWater _agl && {isNull ((_hits select 0) select 2)}) exitWith { false };

private _blocked = false;
{
    if (!_blocked) then {
        private _box = boundingBoxReal _x;
        _box params ["_min", "_max"];
        private _rel = _x worldToModel _agl;
        if (
            (_rel # 0) >= (_min # 0) && {(_rel # 0) <= (_max # 0)} &&
            {(_rel # 1) >= (_min # 1)} && {(_rel # 1) <= (_max # 1)} &&
            {(_rel # 2) >= (_min # 2)} && {(_rel # 2) <= (_max # 2)}
        ) then { _blocked = true };
    };
} forEach (_agl nearEntities [["LandVehicle", "Air", "Ship"], 20]);

!_blocked
