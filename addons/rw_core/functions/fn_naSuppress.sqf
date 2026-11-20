/*
    The automatic rifleman's opening burst: about 5 s of fire at a fixed point 3 m above where the ambushed group's
    leader stood when the line sprang, so the rounds crack over the kill zone. It does not follow anyone. Then he
    joins the fight. Server only; must be spawned.

    The AI only lifts its weapon toward a real target, so the aim point is an invisible, invulnerable VR soldier of
    the trigger side, the same build as the target in RW_fnc_trSignalShot. Other systems skip it by RW_signalTarget.
    AUTOTARGET is off so he does not switch to the players he was just told about. forceWeaponFire shoots along the
    barrel as it is, so each burst waits until the barrel points at the target, and FSM goes off once it does,
    because in combat the FSM would otherwise pull the aim onto the players.
    _label names the site in debug logs; empty turns them off.
*/
params [["_shooter", objNull, [objNull]], ["_aimPos", [0, 0, 0], [[]]], ["_triggerSide", west, [west]], ["_label", "", [""]]];

if (!isServer || {!alive _shooter}) exitWith {};

private _debug = _label isNotEqualTo "";

private _targetGroup = createGroup [_triggerSide, true];
private _target = _targetGroup createUnit ["C_Soldier_VR_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
_target setVariable ["RW_signalTarget", true, true];
for "_i" from 0 to 5 do {
    _target setObjectTextureGlobal [_i, ""];
    _target setObjectMaterialGlobal [_i, ""];
};
_target allowDamage false;
_target addEventHandler ["HandleDamage", { 0 }];
_target setSpeaker "NoVoice";
_target setVariable ["vn_sam_disable_death_noise", true, true];
{ _target disableAI _x } forEach ["MOVE", "TARGET", "AUTOTARGET", "FSM"];
// A simulated unit falls, so it hangs from a networked empty helipad; a local anchor would log a non-network reference.
private _anchor = createVehicle ["Land_HelipadEmpty_F", _aimPos, [], 0, "CAN_COLLIDE"];
_anchor setPosATL _aimPos;
_target attachTo [_anchor, [0, 0, 3]];

private _weapon = primaryWeapon _shooter;
_shooter selectWeapon _weapon;
_shooter disableAI "AUTOTARGET";
_shooter reveal [_target, 4];
_shooter doWatch _target;
_shooter doTarget _target;

// Cross product of the aim line and the barrel is the sine of the angle between them; 0.1 is about 6 degrees.
private _fnc_aimed = {
    private _toTarget = (eyePos _shooter) vectorFromTo (getPosASL _target vectorAdd [0, 0, 1]);
    vectorMagnitude (_toTarget vectorCrossProduct (_shooter weaponDirection _weapon)) < 0.1
};

private _ready = time + 3;
waitUntil { sleep 0.1; !alive _shooter || {time > _ready} || {call _fnc_aimed} };

private _bursts = 0;
if (alive _shooter && {call _fnc_aimed}) then {
    _shooter disableAI "FSM";
    private _muzzle = (weaponState _shooter) select 1;
    // A FullAuto call fires a real burst on weapons that have it; others use their first listed mode.
    private _modes = getArray (configFile >> "CfgWeapons" >> _weapon >> "modes");
    private _mode = "FullAuto";
    if !("FullAuto" in _modes) then {
        _mode = [_muzzle, _modes select 0] select (_modes isNotEqualTo [] && {(_modes select 0) != "this"});
    };

    private _end = time + 5;
    while { time < _end && {alive _shooter} } do {
        // Recoil lifts the barrel off the point; a call made then would go wide, so it waits for the aim to settle.
        if (call _fnc_aimed) then {
            _shooter forceWeaponFire [_muzzle, _mode];
            _bursts = _bursts + 1;
        };
        sleep 0.4;
    };
};

deleteVehicle _target;
deleteVehicle _anchor;
deleteGroup _targetGroup;
if (alive _shooter) then {
    _shooter enableAI "FSM";
    _shooter enableAI "AUTOTARGET";
    _shooter doWatch objNull;
    _shooter doTarget objNull;
};

if (_debug) then {
    diag_log format ["RW %1: automatic rifleman %2 fired %3 overhead bursts.", _label, typeOf _shooter, _bursts];
};
