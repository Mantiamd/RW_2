/*
    Creates a tracker dog for _group and starts its behaviour (RW_fnc_trDogTick every second). Returns the dog, or
    objNull when it could not be created. Server only.

    The dog is in its own group on the tracker side, so it doesn't take part in the trackers' formation or
    command. AI don't shoot at animals, so an invisible, invulnerable unit of the tracker side rides on the dog
    as a target: enemy AI shoot at it and their rounds hit the dog.
*/
params [
    ["_tracker", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_group", grpNull, [grpNull]]
];

if (!isServer || {isNull _group}) exitWith { objNull };

private _side = side _group;
private _dogGroup = createGroup [_side, true];
private _dog = _dogGroup createUnit [selectRandom (_settings get "dogClassnames"), getPosATL leader _group, [], 5, "NONE"];
if (isNull _dog) exitWith {
    deleteGroup _dogGroup;
    [format ["Tracker '%1' failed to spawn its dog.", _tracker get "id"]] call RW_fnc_warn;
    objNull
};

_dog setSpeaker "NoVoice";
_dog setBehaviour "CARELESS";
_dog setVariable ["BIS_fnc_animalBehaviour_disable", true, true];
// SOG Prairie Fire plays a human death scream otherwise.
_dog setVariable ["vn_sam_disable_death_noise", true, true];

private _magnetGroup = createGroup [_side, true];
private _magnet = _magnetGroup createUnit ["C_Soldier_VR_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
if (!isNull _magnet) then {
    for "_i" from 0 to 5 do {
        _magnet setObjectTextureGlobal [_i, ""];
        _magnet setObjectMaterialGlobal [_i, ""];
    };
    _magnet allowDamage false;
    _magnet addEventHandler ["HandleDamage", { 0 }];
    _magnet setSpeaker "NoVoice";
    _magnet setVariable ["vn_sam_disable_death_noise", true, true];
    { _magnet disableAI _x } forEach ["MOVE", "TARGET", "AUTOTARGET", "FSM"];
    _magnet setUnitPos "MIDDLE";
    _magnet attachTo [_dog, [0, 0, 0.2]];
    _magnet setObjectScale 0.6;
    _dog setVariable ["RW_tracker_magnet", _magnet];
};

_dog setVariable ["RW_tracker", _tracker];
_dog addEventHandler ["Killed", {
    params ["_dog"];
    private _tracker = _dog getVariable "RW_tracker";
    deleteVehicle (_dog getVariable ["RW_tracker_magnet", objNull]);
    // A hunt that deletes its dog where it stands sets this so the removal is not a kill and makes no sound.
    if (_dog getVariable ["RW_tracker_silentDelete", false]) exitWith {};
    [_dog, ["boomerYelp", "boomerYelp2"]] call RW_fnc_trSound;
    _tracker set ["dogsKilled", (_tracker get "dogsKilled") + 1];
    [_tracker] call (_tracker get "report");
}];

_group setVariable ["RW_tracker_dog", _dog];
_tracker set ["dogs", (_tracker get "dogs") + 1];

[RW_fnc_trDogTick, 1, [_dog, _group, _settings]] call CBA_fnc_addPerFrameHandler;

_dog
