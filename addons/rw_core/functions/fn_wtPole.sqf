/*
    Spawns one pole of a Wiretap objective from its RW_fnc_wtLine entry, poleOffset metres out from the road object
    on the side given by _index (even poles one side, odd the other), with a wire from its top into the ground each
    way along the road. The road width is not used: the reported width sits inside the dirt on these roads. Returns
    the pole, or objNull when the spot is on a bridge, in water or inside a Home Base area. Server only.
*/
params [["_objective", createHashMap, [createHashMap]], ["_entry", [], [[]]], ["_index", 0, [0]]];

private _settings = _objective get "settings";
_entry params ["_roadPos", "_heading", "_width", "_bridge"];

private _side = _heading + ([90, -90] select (_index % 2));
private _pos = _roadPos getPos [_settings get "poleOffset", _side];
_pos set [2, 0];

// Before anything is hidden, so a pole never clears a base's buildings either.
if (_bridge || {surfaceIsWater _pos} || {!([_pos] call RW_fnc_hbOutside)}) exitWith {
    if (_settings get "debug") then {
        diag_log format ["RW Wiretap '%1': pole %2 skipped, its spot is on a bridge, in water or inside a Home Base area.", _objective get "id", _index + 1];
    };
    objNull
};

private _clearRadius = _settings get "clearRadius";
if (_clearRadius > 0) then {
    { _x hideObjectGlobal true } forEach (nearestTerrainObjects [_pos, ["TREE", "SMALL TREE", "BUSH", "HOUSE", "WALL", "FENCE"], _clearRadius, false, true]);
};

private _pole = createVehicle [_settings get "poleClass", _pos, [], 0, "CAN_COLLIDE"];
_pole setDir _heading;
_pole setPosATL _pos;
_pole setVectorUp [0, 0, 1];
// A pole knocked down by a vehicle would leave its wires hanging in the air.
_pole allowDamage false;
_pole enableSimulationGlobal false;

private _height = _settings get "poleHeight";
private _top = [_pos select 0, _pos select 1, _height];
{
    private _ground = _pos getPos [_settings get "wireLength", _x];
    _ground set [2, 0];
    [_top, _ground] call RW_fnc_wtWire;

    private _patchClass = _settings get "wireGroundClass";
    if (_patchClass isNotEqualTo "") then {
        private _patch = createVehicle [_patchClass, _ground, [], 0, "CAN_COLLIDE"];
        _patch setDir _x;
        _patch setPosATL _ground;
    };
} forEach [_heading, _heading + 180];

_pole setVariable ["RW_wiretap_objective", _objective];
// Away from the road, where the tap's own wire runs once one is planted.
_pole setVariable ["RW_wiretap_away", _side];
// Public because the player actions read them. [tapItem, allowedClasses, retrievalDelay, climbSpeed,
// workDuration, poleHeight]
_pole setVariable ["RW_wiretap_config", [
    _settings get "tapItem",
    _settings get "allowedClasses",
    _settings get "retrievalDelay",
    _settings get "climbSpeed",
    _settings get "workDuration",
    _height
], true];
// The line's tap state for the actions: open, tapped or retrieved. Separate from the objective status, which
// tracks the defenders as well.
_pole setVariable ["RW_wiretap_state", ["open", "retrieved"] select ((_objective get "status") == "retrieved"), true];

_pole
