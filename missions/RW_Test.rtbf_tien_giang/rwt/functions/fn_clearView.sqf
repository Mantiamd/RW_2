/*
    RWT_fnc_clearView: hides, on this machine only, the terrain trees and bushes that stand in a camera's view, so a
    test picture shows what it is aimed at instead of leaves. Run it on the machine that takes the picture, just
    before the screenshot, and show them again afterwards:

        private _hidden = [_eye, _target] call RWT_fnc_clearView;
        ... screenshot ...
        { _x hideObject false } forEach _hidden;

    _eye and _target are positions above the ground (AGL). Hidden: every tree or bush whose crown reaches into a cone
    from _eye to _target, 2 m either side at the eye and widening about 0.8 m per metre out (a default camera's field
    of view; at least (_clearR max 4) m by the target), so the foreground at the picture's edges is cleared too, not
    only the middle line; and, with _clearR > 0, every one within _clearR m (plus
    its crown) of _target. Ones already hidden (an objective site's clearRadius) are left alone, so showing the
    returned ones again never brings those back. hideObject is local: nobody else sees the change.
*/
// _keep: objects never hidden, such as a composition's own trees in its as-built picture.
params [["_eye", [], [[]]], ["_target", [], [[]]], ["_clearR", 0, [0]], ["_keep", [], [[]]]];

if (count _eye < 3 || {count _target < 2}) exitWith { [] };
private _a = [_eye select 0, _eye select 1, 0];
private _b = [_target select 0, _target select 1, 0];
private _targetH = if (count _target > 2) then { _target select 2 } else { 1 };
// A plant by its model's name or path.
private _fnc_isPlant = {
    private _m = getModelInfo _this;
    toLowerANSI ((_m select 0) + " " + (_m select 1)) regexMatch ".*(vegetation|plant|bamboo|tree|bush|palm|\\t_|\\b_|^t_|^b_).*"
};
private _ab = _b vectorDiff _a;
private _len = _a distance2D _b;
private _endW = _clearR max 4;
private _hide = [];
{
    private _o = getPosATL _x;
    private _crown = ((((boundingBoxReal _x) select 2) / 2) min 8) max 1.5;
    private _t = if (_len < 0.1) then { 1 } else { ((([_o select 0, _o select 1, 0] vectorDiff _a) vectorDotProduct _ab) / (_len * _len)) max 0 min 1 };
    private _off = (_a vectorAdd (_ab vectorMultiply _t)) distance2D _o;
    // Between the camera and the target the cone widens as the picture does (about 0.8 m either side per metre out,
    // a default camera's field of view), so stalks at the picture's edges near the camera go too. At or past the
    // target (_t = 1) only the target's own area counts.
    private _width = if (_t < 1) then { (2 + ((_t * _len) * 0.8)) max (_t * _endW) } else { _endW };
    if ((_off < _crown + _width) || {_clearR > 0 && {(_o distance2D _b) < _clearR + _crown}}) then { _hide pushBack _x };
} forEach (call {
    // Trees and bushes by type, and plants a terrain lists without one by their model name or path (the bamboo
    // stand at hvt_1_5, vn_bamboo_trees_01_lc.p3d, was missed by type), also among objects placed on the map
    // rather than built into the terrain.
    private _mid = (_a vectorAdd _b) vectorMultiply 0.5;
    // Far enough from the middle to reach the cone's wide end beside the target.
    private _r = _len + _endW + 10;
    private _typed = nearestTerrainObjects [_mid, ["TREE", "SMALL TREE", "BUSH"], _r, false, true];
    private _others = ((nearestTerrainObjects [_mid, [], _r, false, true]) + (nearestObjects [_mid, [], _r, true])) - _typed;
    private _byModel = (_others arrayIntersect _others) select { !(_x isKindOf "AllVehicles") && {_x call _fnc_isPlant} };
    ((_typed + _byModel) - _keep) select { !isObjectHidden _x }
});
{ _x hideObject true } forEach _hide;
// Last, whatever plant is still the first thing on the line from the eye to the target, up to 10 of them, so one the
// searches missed doesn't stand right in front of the camera.
private _eyeASL = AGLToASL _eye;
private _targetASL = AGLToASL [_target select 0, _target select 1, _targetH];
for "_i" from 1 to 10 do {
    private _hit = lineIntersectsSurfaces [_eyeASL, _targetASL, objNull, objNull, true, 1, "VIEW", "FIRE"];
    if (_hit isEqualTo []) exitWith {};
    private _o = (_hit select 0) select 3;
    if (isNull _o) then { _o = (_hit select 0) select 2 };
    if (isNull _o || {_o in _keep} || {isObjectHidden _o} || {_o isKindOf "AllVehicles"} || {!(_o call _fnc_isPlant)}) exitWith {};
    _o hideObject true;
    _hide pushBack _o;
};
_hide
