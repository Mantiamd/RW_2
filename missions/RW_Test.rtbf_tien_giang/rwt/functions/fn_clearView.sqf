/*
    RWT_fnc_clearView: hides, on this machine only, the terrain trees and bushes that stand in a camera's view, so a
    test picture shows what it is aimed at instead of leaves. Run it on the machine that takes the picture, just
    before the screenshot, and show them again afterwards:

        private _hidden = [_eye, _target] call RWT_fnc_clearView;
        ... screenshot ...
        { _x hideObject false } forEach _hidden;

    _eye and _target are positions above the ground (AGL). Hidden: every tree or bush whose crown comes within 1 m of
    the line from _eye to _target, where the line is lower than its top + 1 m, and, with _clearR > 0, every one within
    _clearR m (plus its crown) of _target. Ones already hidden (an objective site's clearRadius) are left alone, so
    showing the returned ones again never brings those back. hideObject is local: nobody else sees the change.
*/
params [["_eye", [], [[]]], ["_target", [], [[]]], ["_clearR", 0, [0]]];

if (count _eye < 3 || {count _target < 2}) exitWith { [] };
private _a = [_eye select 0, _eye select 1, 0];
private _b = [_target select 0, _target select 1, 0];
private _targetH = if (count _target > 2) then { _target select 2 } else { 1 };
private _ab = _b vectorDiff _a;
private _len = _a distance2D _b;
private _hide = [];
{
    private _o = getPosATL _x;
    private _bb = boundingBoxReal _x;
    private _crown = (((_bb select 2) / 2) min 8) max 1.5;
    private _top = (_o select 2) + (((_bb select 1) select 2) - ((_bb select 0) select 2));
    private _t = if (_len < 0.1) then { 1 } else { ((([_o select 0, _o select 1, 0] vectorDiff _a) vectorDotProduct _ab) / (_len * _len)) max 0 min 1 };
    private _off = (_a vectorAdd (_ab vectorMultiply _t)) distance2D _o;
    private _lineH = ((_eye select 2) * (1 - _t)) + (_targetH * _t);
    if ((_off < _crown + 1 && {_lineH < _top + 1}) || {_clearR > 0 && {(_o distance2D _b) < _clearR + _crown}}) then { _hide pushBack _x };
} forEach ((nearestTerrainObjects [(_a vectorAdd _b) vectorMultiply 0.5, ["TREE", "SMALL TREE", "BUSH"], (_len / 2) + _clearR + 10, false, true]) select { !isObjectHidden _x });
{ _x hideObject true } forEach _hide;
_hide
