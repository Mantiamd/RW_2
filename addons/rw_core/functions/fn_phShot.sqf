/*
    Checks a photo _unit just took and sends what it shows to the server:
    - the nearest Photograph target within its photo distance with part of it in frame and in clear view, or behind
      no more than six plants. Without one, a target that failed only for its distance or for foliage is sent with
      that reason, so the player can be told;
    - when recon photos are on, every enemy man, vehicle, static weapon, body or wreck in frame and in clear view
      that is big enough in the picture to make out. Foliage is not forgiven here: nobody gets credit for men they
      could not see.
    Runs on the photographer's machine, because only it knows the view the photo was taken through. Called by the
    SOG picture event handler from RW_fnc_phCamera.
*/
params [["_unit", objNull, [objNull]]];

if (isNull _unit || {isNil "RW_photograph_classes"}) exitWith {};

private _eye = eyePos _unit;

private _fnc_inFrame = {
    private _screen = worldToScreen ASLToAGL _this;
    _screen isNotEqualTo []
        && {(_screen select 0) >= safeZoneX} && {(_screen select 0) <= safeZoneX + safeZoneW}
        && {(_screen select 1) >= safeZoneY} && {(_screen select 1) <= safeZoneY + safeZoneH}
};

// The centre and the corners of the bounding box, in world (ASL) positions. A _scale below 1 draws the corners in
// towards the centre: the box's own corners are mostly in open air beside the object.
private _fnc_boxPoints = {
    params ["_object", ["_scale", 1]];
    (boundingBoxReal _object) params ["_min", "_max"];
    private _centre = (_min vectorAdd _max) vectorMultiply 0.5;
    _min = _centre vectorAdd ((_min vectorDiff _centre) vectorMultiply _scale);
    _max = _centre vectorAdd ((_max vectorDiff _centre) vectorMultiply _scale);
    private _points = [_centre];
    {
        private _px = _x;
        {
            private _py = _x;
            { _points pushBack [_px, _py, _x] } forEach [_min select 2, _max select 2];
        } forEach [_min select 1, _max select 1];
    } forEach [_min select 0, _max select 0];
    _points apply { _object modelToWorldVisualWorld _x }
};

// True when any point is in frame and at least 40% visible, so an object partly behind cover or at the frame edge
// still counts when enough of it shows.
private _fnc_seen = {
    params ["_object", "_points"];
    (_points findIf {
        (_x call _fnc_inFrame) && {([_unit, "VIEW", _object] checkVisibility [_eye, _x]) >= 0.4}
    }) != -1
};

// The largest screen extent of the bounding box, as a share of the screen height.
private _fnc_screenSize = {
    params ["_object"];
    private _screen = ((_object call _fnc_boxPoints) apply { worldToScreen ASLToAGL _x }) select { _x isNotEqualTo [] };
    if (count _screen < 2) exitWith { 0 };
    private _xs = _screen apply { _x select 0 };
    private _ys = _screen apply { _x select 1 };
    (((selectMax _xs) - (selectMin _xs)) max ((selectMax _ys) - (selectMin _ys))) / safeZoneH
};

// ---------------------------------------------------------------- Photograph targets
// A few leaves in the way can take the game's own visibility below 40% in a photo that looks fine to the player.
// The limit suits the dense jungle most missions are played in.
private _maxPlants = 6;

// How many plants stand before a target: 0 when it is in clear view, otherwise the fewest on any line to a point in
// frame, or -1 when it is out of frame or something other than plants hides it.
private _fnc_plantsBefore = {
    params ["_object"];
    private _inner = [_object, 0.6] call _fnc_boxPoints;
    if ([_object, (_object call _fnc_boxPoints) + _inner] call _fnc_seen) exitWith { 0 };
    // A line without a plant on it was refused for something else, such as smoke, and that still counts.
    private _counts = ((_inner select { _x call _fnc_inFrame }) apply { [_eye, _x, _unit, _object] call RW_fnc_phPlants }) select { _x > 0 };
    if (_counts isEqualTo []) then { -1 } else { selectMin _counts }
};

private _target = objNull;
private _miss = [];  // [target, "foliage" or "far"]: the one that came closest to counting, when none did
if (count RW_photograph_classes > 0) then {
    private _range = 0;
    { _range = _range max _y } forEach RW_photograph_classes;

    // Only objects RW_fnc_phSpawn marked count, so a decoy or a map object of the same class is never the target.
    private _candidates = (nearestObjects [_unit, keys RW_photograph_classes, _range]) select {
        private _maxDistance = _x getVariable "RW_photograph";
        !isNil "_maxDistance" && {_unit distance _x <= _maxDistance}
    };
    {
        private _plants = _x call _fnc_plantsBefore;
        if (_plants >= 0 && {_plants <= _maxPlants}) exitWith { _target = _x; _miss = [] };
        if (_plants > _maxPlants && {_miss isEqualTo []}) then { _miss = [_x, "foliage"] };
    } forEach _candidates;

    // Too far away: only a target that is big enough in the picture to make out, and would have counted closer up.
    if (isNull _target && {_miss isEqualTo []}) then {
        private _minSize = (missionNamespace getVariable ["RW_photograph_recon", createHashMap]) getOrDefault ["minSize", 0.015];
        private _far = (nearestObjects [_unit, keys RW_photograph_classes, _range + 500]) select {
            private _maxDistance = _x getVariable "RW_photograph";
            !isNil "_maxDistance" && {_unit distance _x > _maxDistance} && {([_x] call _fnc_screenSize) >= _minSize}
        };
        private _index = _far findIf {
            private _plants = _x call _fnc_plantsBefore;
            _plants >= 0 && {_plants <= _maxPlants}
        };
        if (_index != -1) then { _miss = [_far select _index, "far"] };
    };
};

// ---------------------------------------------------------------- Recon subjects
private _subjects = [];
private _rejected = [0, 0, 0];  // out of frame or blocked, too small, cap reached
if (!isNil "RW_photograph_recon") then {
    private _range = RW_photograph_recon get "range";
    private _minSize = RW_photograph_recon get "minSize";
    private _maxSubjects = RW_photograph_recon get "maxSubjects";
    private _ownSide = side group _unit;

    // nearEntities leaves out bodies and wrecks, which BDA photos need, so the dead are added from allDead.
    private _found = _unit nearEntities [["CAManBase", "LandVehicle", "Air", "Ship"], _range];
    { if (_unit distance _x <= _range) then { _found pushBackUnique _x } } forEach allDead;
    _found = _found apply { [_unit distance _x, _x] };
    _found sort true;

    {
        private _object = _x select 1;
        if (_object == _unit || {isObjectHidden _object} || {_object isKindOf "ParachuteBase"}) then { continue };
        private _isMan = _object isKindOf "CAManBase";
        // Men aboard a vehicle are recorded with it, as its crew.
        if (_isMan && {!isNull objectParent _object}) then { continue };

        // Living men and crewed vehicles show their group's side; the dead and empty vehicles their class's side.
        private _crewed = alive _object && {_isMan || {(crew _object) findIf { alive _x } != -1}};
        private _side = if (_crewed) then {
            [side group _object, side _object] select !_isMan
        } else {
            [east, west, independent] param [getNumber (configOf _object >> "side"), sideUnknown]
        };
        if (_side == sideUnknown || {_side == civilian} || {(_side getFriend _ownSide) >= 0.6}) then { continue };

        // Box corners lie in open air beside a man, so men are tested at the head, chest and hips.
        private _points = if (_isMan) then {
            [eyePos _object, aimPos _object, (getPosASL _object) vectorAdd [0, 0, 0.3]]
        } else {
            _object call _fnc_boxPoints
        };
        if !([_object, _points] call _fnc_seen) then { _rejected set [0, (_rejected select 0) + 1]; continue };

        // Too small to make out.
        if (([_object] call _fnc_screenSize) < _minSize) then { _rejected set [1, (_rejected select 1) + 1]; continue };

        if (count _subjects >= _maxSubjects) then { _rejected set [2, (_rejected select 2) + 1]; continue };
        _subjects pushBack _object;
    } forEach _found;
};

// Debug: a photo that misses every Photograph target tells the server what the camera saw, so a miss in play can be
// told apart: the view somewhere else, the target too far, out of frame or behind cover, or not marked at all.
if (isNull _target && {missionNamespace getVariable ["RW_photograph_debug", false]}) then {
    private _camera = AGLToASL positionCameraToWorld [0, 0, 0];
    private _cameraAhead = (AGLToASL positionCameraToWorld [0, 0, 1]) vectorDiff _camera;
    private _viewDir = getCameraViewDirection _unit;
    private _fnc_bearing = { round ((((_this select 0) atan2 (_this select 1)) + 360) % 360) };

    // Every object of a registered class nearby, marked or not, nearest first, up to 5.
    private _range = 0;
    { _range = _range max _y } forEach RW_photograph_classes;
    private _nearby = if (count RW_photograph_classes > 0) then {
        nearestObjects [_unit, keys RW_photograph_classes, _range + 300]
    } else { [] };
    private _targets = [];
    {
        if (count _targets >= 5) then { break };
        private _object = _x;
        private _points = _object call _fnc_boxPoints;
        private _inFrame = { _x call _fnc_inFrame } count _points;
        private _bestView = 0;
        { _bestView = _bestView max ([_unit, "VIEW", _object] checkVisibility [_eye, _x]) } forEach _points;
        private _screen = worldToScreen ASLToAGL (_points select 0);
        _targets pushBack [
            typeOf _object,
            round (_unit distance _object),
            _object getVariable ["RW_photograph", -1],
            ((getPosASL _object) vectorDiff _eye) call _fnc_bearing,
            format ["%1/%2", _inFrame, count _points],
            (round (_bestView * 100)) / 100,
            _screen apply { (round (_x * 100)) / 100 },
            _object call _fnc_plantsBefore
        ];
    } forEach _nearby;

    private _report = [
        name _unit,
        mapGridPosition _unit,
        (round ((_camera distance _eye) * 10)) / 10,
        _viewDir call _fnc_bearing,
        _cameraAhead call _fnc_bearing,
        cameraView,
        currentWeapon _unit,
        (round ((deg getObjectFOV _unit) * 10)) / 10,
        cameraOn == vehicle _unit,
        _rejected,
        _targets,
        _miss param [1, ""]
    ];
    diag_log format ["RW Photograph miss (client): %1", _report];
    _report remoteExec ["RW_fnc_phMiss", 2];
};

// Candidates left out still go to the server, which logs them in debug for tuning, and answers the player.
if (isNull _target && {_miss isEqualTo []} && {_subjects isEqualTo []} && {(_rejected select 0) + (_rejected select 1) + (_rejected select 2) == 0}) exitWith {
    hint (["There is no objective in this photo.", "Nothing of note in this photo."] select (!isNil "RW_photograph_recon"));
};

private _view = getCameraViewDirection _unit;
private _facing = ((_view select 0) atan2 (_view select 1) + 360) % 360;

[_target, _unit, _subjects, round _facing, _rejected, _miss] remoteExec ["RW_fnc_phPhoto", 2];
