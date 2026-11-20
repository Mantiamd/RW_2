/*
    Puts a resident to bed or wakes him. Server only; the unit is local here.

    "apply" finds the floor under his bed (the building position sits about a foot above it), lays him and a
    sleeping mat on that surface, and plays the sleep move. MOVE is turned off and the move is re-applied by the
    village tick, so he lies down and stays down instead of being snapped into a frozen pose. playMoveNow only
    changes the machine that runs it, so it is sent to every machine, JIP included, with the unit as the JIP ID
    so a later move replaces it. "wake" undoes it. The asleep flag is public because the ACE action hides while
    he sleeps.
*/
params [["_village", createHashMap, [createHashMap]], ["_resident", createHashMap, [createHashMap]], ["_mode", "", [""]]];

private _unit = _resident get "unit";
if (isNull _unit) exitWith {};
private _settings = _village get "settings";

if (_mode == "apply") exitWith {
    private _bed = _resident get "home";
    private _asl = AGLtoASL _bed;
    // Start just above the building position and cast down, so the first hit is the floor he was floating over.
    private _from = _asl vectorAdd [0, 0, 0.2];
    private _down = _asl vectorAdd [0, 0, -1.5];
    private _surfaces = lineIntersectsSurfaces [_from, _down, _unit, objNull, true, 1, "GEOM", "NONE"];
    if (_surfaces isEqualTo []) then {
        _surfaces = lineIntersectsSurfaces [_from, _down, _unit, objNull, true, 1, "VIEW", "FIRE"];
    };

    private _floor = _asl;
    private _normal = [0, 0, 1];
    if (_surfaces isNotEqualTo []) then {
        private _row = _surfaces select 0;
        _normal = _row select 1;
        if ((_normal select 2) < 0.3) then { _normal = [0, 0, 1] };
        _floor = (_row select 0) vectorAdd (_normal vectorMultiply 0.02);
    };

    private _dir = random 360;
    _unit setPosASL _floor;
    _unit setDir _dir;

    private _mats = _settings get "sleepMatClassnames";
    if (_mats isNotEqualTo []) then {
        private _mat = createVehicle [selectRandom _mats, ASLToATL _floor, [], 0, "CAN_COLLIDE"];
        // Simulation off before the position is set, so the mat cannot bob up onto its own collision.
        _mat enableSimulationGlobal false;
        _mat allowDamage false;
        _mat setDir _dir;
        _mat setPosASL (_floor vectorAdd (_normal vectorMultiply -0.02));
        _mat setVectorUp _normal;
        _resident set ["mat", _mat];
    };

    _unit disableAI "MOVE";
    doStop _unit;
    private _pose = selectRandom (_settings get "sleepAnimations");
    _resident set ["pose", _pose];
    _resident set ["posed", true];
    _unit setVariable ["RW_ca_asleep", true, true];
    [_unit, _pose] remoteExec ["playMoveNow", 0, _unit];
    _resident set ["state", "sleep"];
};

if (_mode == "wake") then {
    private _mat = _resident get "mat";
    if (!isNull _mat) then { deleteVehicle _mat };
    _resident set ["mat", objNull];

    [_unit, ""] remoteExec ["switchMove", 0, _unit];
    _unit enableAI "MOVE";
    _resident set ["posed", false];
    _resident set ["pose", ""];
    _unit setVariable ["RW_ca_asleep", false, true];
};
