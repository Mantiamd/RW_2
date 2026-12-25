/*
    Reading pose for the notebook, using TSP Animate's map gesture and an unfolded map when that mod is loaded.
    Each machine plays it on its own copy of the unit. Without TSP Animate the notebook still opens.
*/
params [["_unit", objNull, [objNull]], ["_start", false, [false]]];

if (isNull _unit) exitWith {};
if (isNil "tsp_fnc_gesture_play" || {isNil "tsp_fnc_gesture_stop"}) exitWith {};
if !(isClass (configFile >> "CfgGesturesMale" >> "States" >> "tsp_animate_map_loop")) exitWith {};

if (_start) exitWith {
    [_unit, "tsp_animate_map_in", "tsp_animate_map_loop", "tsp_common_stop", true, true] spawn tsp_fnc_gesture_play;

    // Local: this runs on every machine, so a global one would be made once per player.
    private _prop = createSimpleObject ["\A3\Structures_F\Items\Documents\Map_unfolded_F.p3d", [0, 0, 0], true];
    _unit setVariable ["RW_notebookProp", _prop];
    _prop attachTo [_unit, [-0.01, 0.01, -0.01], "leftHand", true];

    if (!isNil "tsp_fnc_rotate") then {
        [_prop, [50, 170, -90]] call tsp_fnc_rotate;
    };
};

[_unit] call tsp_fnc_gesture_stop;

private _prop = _unit getVariable ["RW_notebookProp", objNull];
if (!isNull _prop) then {
    detach _prop;
    deleteVehicle _prop;
};
_unit setVariable ["RW_notebookProp", objNull];
