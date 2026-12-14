/*
    Spawns a Brightlight objective: clears the ground, spawns the wreck and sets it burning, spawns its defenders, drops the ejector seat
    or empty parachute into a random direction from the wreck and places the pilot a random direction from where it lands, or
    from the wreck when the crash type drops nothing. When an earlier cycle rescued or lost the pilot, the wreck stands
    alone. Returns grpNull, because the objective spawns once. Server only; called by RW_fnc_spawnScheduler.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_pos", [], [[]]]];

if (!isServer) exitWith { grpNull };

private _id = _objective get "id";
private _over = (_objective get "status") in ["rescued", "failed"];

// The wreck keeps its simulation, because the fire module damages it and a frozen object would not take that damage.
private _composition = _settings get "composition";
private _wreckIndex = _composition findIf { (toLower (_x select 0)) find "wreck" >= 0 };
private _objects = [_composition, _pos, _settings get "direction", _settings, _wreckIndex] call RW_fnc_objectiveSite;
[_objective, _objects, _wreckIndex] call RW_fnc_blEffects;

// The rings run through jungle, streams and paddies, so another direction is tried before falling back to the first
// dry spot found, or to _centre itself.
private _fnc_dryPos = {
    params ["_centre", "_min", "_max", "_class"];
    private _found = [];
    for "_i" from 1 to 10 do {
        private _try = _centre getPos [_min + random (_max - _min), random 360];
        // Never inside a Home Base exclusion area.
        if (surfaceIsWater _try || {!([_try] call RW_fnc_hbOutside)}) then { continue };
        if (_found isEqualTo []) then { _found = _try };
        private _free = _try findEmptyPosition [0, 5, _class];
        if (_free isNotEqualTo [] && {!surfaceIsWater _free} && {[_free] call RW_fnc_hbOutside}) exitWith { _found = _free };
    };
    _found
};

private _groups = [];
private _anchor = _pos;
if (!_over) then {
    _objective set ["status", "spawned"];
    _groups = [_objective, _settings, _pos] call RW_fnc_objectiveGarrison;
    [_pos, _settings, _objective] call RW_fnc_objectiveSmell;

    private _drop = _settings get "drop";
    if (_drop isNotEqualTo "") then {
        private _dropClass = [_settings get "seatClass", "NonSteerable_Parachute_F"] select (_drop == "chute");
        private _landPos = [_pos, _settings get "seatMinDistance", _settings get "seatMaxDistance", _dropClass] call _fnc_dryPos;
        if (_landPos isEqualTo []) exitWith {
            [format ["Brightlight '%1' found no dry ground for the %2, so nothing falls.", _id, ["ejector seat", "parachute"] select (_drop == "chute")]] call RW_fnc_warn;
        };
        _landPos set [2, 0];
        _anchor = _landPos;
        _objective set ["seatPos", _landPos];
        _objective set ["seatGrid", [_landPos] call RW_fnc_posToGrid];
        [_objective, _settings, _landPos] call RW_fnc_blSeat;
    };

    private _pilot = _settings get "pilot";
    private _pilotPos = [_anchor, _settings get "pilotMinDistance", _settings get "pilotMaxDistance", _pilot get "class"] call _fnc_dryPos;
    if (_pilotPos isEqualTo []) then {
        [format ["Brightlight '%1' found no dry ground for the pilot, so he is placed beside the %2.", _id, ["wreck", ["seat", "parachute"] select ((_settings get "drop") == "chute")] select (_anchor isNotEqualTo _pos)]] call RW_fnc_warn;
        _pilotPos = _anchor getPos [3, random 360];
    };
    _pilotPos set [2, 0];
    [_objective, _settings, _pilotPos] call RW_fnc_blPilot;
};

[_objective] call RW_fnc_blReport;

if (_settings get "debug") then {
    private _unitCount = 0;
    { _unitCount = _unitCount + count units _x } forEach _groups;
    diag_log format ["RW Brightlight '%1': spawned %2 objects at grid %3, seat at %4, %5 defender groups with %6 units.",
        _id, count _objects, _objective get "grid", [_objective get "seatGrid", "none"] select ((_objective get "seatGrid") isEqualTo ""),
        count _groups, _unitCount];
};

grpNull
