/*
    True when _this is waterway water: on the map, the surface is water, and the ground is at least 0.3 m below
    sea level. The depth is the same test Civilian Activity uses, so a flooded paddy is not a river.
    Called as `pos call RW_fnc_wyWater`, because the position is _this rather than an argument.
*/
if !(_this isEqualType []) exitWith { false };
if (count _this < 2) exitWith { false };

private _px = _this select 0;
private _py = _this select 1;
_px >= 0 && {_py >= 0} && {_px <= worldSize} && {_py <= worldSize} && {surfaceIsWater _this} && {(getTerrainHeightASL _this) <= -0.3}
