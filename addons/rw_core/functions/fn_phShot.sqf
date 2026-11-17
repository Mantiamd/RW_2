/*
    Checks a photo _unit just took: the nearest Photograph target within its photo distance with part of it in frame
    and in clear view is sent to the server. Runs on the photographer's machine, because only it knows the view the
    photo was taken through. Called by the SOG picture event handler from RW_fnc_phCamera.
*/
params [["_unit", objNull, [objNull]]];

if (isNull _unit || {isNil "RW_photograph_classes"}) exitWith {};

private _range = 0;
{ _range = _range max _y } forEach RW_photograph_classes;

// Only objects RW_fnc_phSpawn marked count, so a decoy or a map object of the same class is never the target.
private _candidates = (nearestObjects [_unit, keys RW_photograph_classes, _range]) select {
    private _maxDistance = _x getVariable "RW_photograph";
    !isNil "_maxDistance" && {_unit distance _x <= _maxDistance}
};

private _fnc_inFrame = {
    private _screen = worldToScreen ASLToAGL _this;
    _screen isNotEqualTo []
        && {(_screen select 0) >= safeZoneX} && {(_screen select 0) <= safeZoneX + safeZoneW}
        && {(_screen select 1) >= safeZoneY} && {(_screen select 1) <= safeZoneY + safeZoneH}
};

private _eye = eyePos _unit;
private _index = _candidates findIf {
    private _target = _x;
    (boundingBoxReal _target) params ["_min", "_max"];
    // The centre and the corners, so a target partly behind cover or at the frame edge still counts when enough of it
    // shows.
    private _points = [(_min vectorAdd _max) vectorMultiply 0.5];
    {
        private _px = _x;
        {
            private _py = _x;
            { _points pushBack [_px, _py, _x] } forEach [_min select 2, _max select 2];
        } forEach [_min select 1, _max select 1];
    } forEach [_min select 0, _max select 0];

    (_points findIf {
        private _point = _target modelToWorldWorld _x;
        (_point call _fnc_inFrame) && {([_unit, "VIEW", _target] checkVisibility [_eye, _point]) >= 0.4}
    }) != -1
};

if (_index == -1) exitWith {
    hint "There is no objective in this photo.";
};

[_candidates select _index, _unit] remoteExec ["RW_fnc_phPhoto", 2];
