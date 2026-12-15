/*
    The air half of a spawn trigger's condition (RW_fnc_spawnScheduler, RW_fnc_apCreate, RW_fnc_ctCreate). The
    trigger area keeps the ground radius; the air radius, in RW_airRadius, is usually much larger, so this measures
    from the trigger's centre itself instead of using thisList. RW_fnc_airNear decides who counts. Server only,
    called from trigger conditions.
*/
params [["_trigger", objNull, [objNull]]];

if (isNull _trigger) exitWith { false };
private _radius = _trigger getVariable ["RW_airRadius", 0];
if (_radius <= 0) exitWith { false };

private _index = ["EAST", "WEST", "GUER", "CIV"] find ((triggerActivation _trigger) select 0);
if (_index == -1) exitWith { false };

[getPosATL _trigger, _radius, [east, west, independent, civilian] select _index] call RW_fnc_airNear
