/*
    Has one tracker fire a few shots into the air, so players hear the trackers marking their trail. Real gunfire,
    so nobody needs a sound broadcast. Server only; trackers are local to the server.

    The AI only tilts its weapon toward a real target, so the shooter is given a temporary one in the sky: an
    invisible, invulnerable VR soldier of _enemySide, attached above and ahead of him (the same unit build as the
    dog's bullet magnet in RW_fnc_trDog). Other systems skip it by its RW_signalTarget variable. It hangs on the
    shooter, so both objects are networked; a local anchor under a networked unit logs a non-network reference.

    forceWeaponFire shoots along the barrel as it is, and the rifle comes up level before it tilts toward the
    target, so a shot the moment the weapon is raised goes flat. The volley is three rounds. It waits until
    weaponDirection is more than 25 degrees above the horizon, and each forceWeaponFire waits again if recoil
    has dropped the barrel. Once the barrel is up, the shooter's FSM is turned off: left on, combat behaviour
    plays a magazine reload after the first forced round and that gesture swallows the rest. A try that gets
    nothing out is retried a few times, then the volley ends so the hunt is not held. If the rifle never
    elevates, nothing is fired. doFire and fireAtTarget follow only when forceWeaponFire gets nothing out. A
    Fired handler counts the rounds and deletes the target once the three are out.

    While the shots run, RW_tracker_signalShot is set on the group and RW_fnc_trHunt issues no moves, because a
    move re-tasks the shooter and drops the fire. The group is raised out of SAFE for the shots, because in SAFE
    the weapon safety swallows them, and the shooter alone goes to COMBAT so he holds his weapon up. Both are
    restored afterwards.
    _label names the zone in debug logs; empty turns them off.
*/
params [["_group", grpNull, [grpNull]], ["_enemySide", west, [west]], ["_label", "", [""]]];

if (!isServer || {isNull _group}) exitWith {};

private _debug = _label isNotEqualTo "";

// Stops stacked triggers (trail found again right after a footprint shot) from firing twice. Only successful
// volleys stamp the time, so a miss does not lock out the next footprint.
if (time - (_group getVariable ["RW_tracker_lastSignal", -999]) < 30) exitWith {
    if (_debug) then { diag_log format ["RW %1: %2 signal shot skipped, fired under 30 s ago.", _label, _group] };
};

// No signalling while fighting.
private _leader = leader _group;
if (!alive _leader || {behaviour _leader == "COMBAT"} || {!isNull (_leader findNearestEnemy _leader)}) exitWith {
    if (_debug) then { diag_log format ["RW %1: %2 signal shot skipped, the group is fighting.", _label, _group] };
};

// Dogs have no weapon. The leader fires when he can, so the signal reads as a command.
private _shooters = (units _group) select { alive _x && {primaryWeapon _x != ""} };
if (_shooters isEqualTo []) exitWith {};
private _shooter = [selectRandom _shooters, _leader] select (_leader in _shooters);

_group setVariable ["RW_tracker_signalShot", true];

[_shooter, _group, _enemySide, _label, _debug] spawn {
    params ["_shooter", "_group", "_enemySide", "_label", "_debug"];

    private _maxRounds = 3;
    private _groupBehaviour = behaviour leader _group;
    private _shooterBehaviour = combatBehaviour _shooter;
    _group setBehaviour "AWARE";
    _shooter setCombatBehaviour "COMBAT";
    _shooter selectWeapon (primaryWeapon _shooter);
    _shooter action ["WeaponInHand", _shooter];
    private _weaponState = weaponState _shooter;
    private _muzzle = _weaponState select 1;
    private _mode = _weaponState select 2;

    // Model space, 25 m ahead and 20 m up: about 39 degrees, high enough to read as firing into the air and
    // still inside typical rifle elevation. It turns with the shooter. The dog ignores RW_signalTarget, so this
    // can sit below triggerHeight, and the rounds come down away from the group.
    private _targetGroup = createGroup [_enemySide, true];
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
    _target attachTo [_shooter, [0, 25, 20]];

    _shooter setVariable ["RW_tracker_signalRounds", 0];
    _shooter setVariable ["RW_tracker_signalMax", _maxRounds];
    _shooter setVariable ["RW_tracker_signalTarget", _target];
    private _firedHandler = _shooter addEventHandler ["Fired", {
        params ["_unit", "_weapon", "_muzzle"];
        // Chamber delay only. A magazine reload is a different gesture, stopped by disabling FSM below.
        _unit setWeaponReloadingTime [_unit, _muzzle, 0];
        private _rounds = (_unit getVariable ["RW_tracker_signalRounds", 0]) + 1;
        _unit setVariable ["RW_tracker_signalRounds", _rounds];
        // The AI keeps engaging while the target exists, so it goes once the volley is out.
        if (_rounds >= (_unit getVariable ["RW_tracker_signalMax", 3])) then {
            deleteVehicle (_unit getVariable ["RW_tracker_signalTarget", objNull]);
        };
    }];

    // weaponDirection's vertical part is the sine of the barrel angle. A raised rifle still points at the
    // horizon, so the weapon-lowered check used to let the first round go out flat.
    private _minPitch = 25;
    private _fnc_pitch = {
        private _z = ((_shooter weaponDirection _muzzle) select 2) max -1;
        asin (_z min 1)
    };
    private _fnc_rounds = { _shooter getVariable ["RW_tracker_signalRounds", 0] };

    _shooter reveal [_target, 4];
    _shooter doWatch _target;
    _shooter doTarget _target;
    private _ready = time + 5;
    waitUntil { sleep 0.2; (call _fnc_pitch) > _minPitch || {time > _ready} || {!alive _shooter} };
    private _elevated = alive _shooter && {(call _fnc_pitch) > _minPitch};

    private _method = "";
    if (_elevated) then {
        // doTarget has already raised the barrel. The FSM would now treat this as a fight and reload.
        _shooter disableAI "FSM";
        {
            if (!alive _shooter || {call _fnc_rounds >= _maxRounds}) exitWith {};
            // A method that already put rounds out has the barrel up. Don't hand the rest of the volley to
            // another order that can snap it back to level.
            if (call _fnc_rounds > 0) exitWith {};
            _method = _x;
            // A dry try is repeated. Three misses ends the method, so a rifle that will not fire cannot hold
            // the hunt the way the old nine-second cycle did.
            private _dry = 0;
            private _maxDry = 3;
            for "_i" from 1 to (_maxRounds + _maxDry) do {
                if (!alive _shooter || {isNull _target} || {call _fnc_rounds >= _maxRounds} || {_dry >= _maxDry}) exitWith {};
                // forceWeaponFire does not aim. Hold the round until the barrel is pointed up again.
                // A low barrel counts as a miss and the volley tries again, instead of stopping.
                private _held = false;
                if (_method == "forceWeaponFire" && {(call _fnc_pitch) <= _minPitch}) then {
                    private _back = time + 1;
                    waitUntil { sleep 0.1; (call _fnc_pitch) > _minPitch || {time > _back} || {!alive _shooter} };
                    _held = (call _fnc_pitch) <= _minPitch;
                };
                if (_held) then {
                    _dry = _dry + 1;
                    if (_debug) then {
                        diag_log format ["RW %1: signal forceWeaponFire held, pitch %2.", _label, round (call _fnc_pitch)];
                    };
                } else {
                    // 0 finishes the current chamber, so the next forced round is not waiting on the last one.
                    if (_method == "forceWeaponFire") then {
                        _shooter setWeaponReloadingTime [_shooter, _muzzle, 0];
                    };
                    private _before = call _fnc_rounds;
                    switch (_method) do {
                        case "forceWeaponFire": { _shooter forceWeaponFire [_muzzle, _mode] };
                        case "doFire": { _shooter doFire _target };
                        case "fireAtTarget": { _shooter fireAtTarget [_target, _muzzle] };
                    };
                    private _wait = time + 1;
                    waitUntil { sleep 0.1; call _fnc_rounds > _before || {time > _wait} || {!alive _shooter} };
                    if (_debug) then {
                        diag_log format ["RW %1: signal %2 try %3 by %4 with %5, %6 round(s) out (lowered %7, behaviour %8, pitch %9).",
                            _label, _method, _i, _shooter, _muzzle, (call _fnc_rounds) - _before, weaponLowered _shooter, behaviour _shooter, round (call _fnc_pitch)];
                    };
                    if (call _fnc_rounds == _before) then {
                        _dry = _dry + 1;
                    } else {
                        if (call _fnc_rounds < _maxRounds) then {
                            // Separate shots, not a burst. If a magazine reload starts anyway, drop it and
                            // put the aim back on the target for the next round.
                            private _gap = time + 1 + random 1;
                            waitUntil {
                                sleep 0.15;
                                if (((weaponState _shooter) select 6) > 0) then {
                                    _shooter setWeaponReloadingTime [_shooter, _muzzle, 0];
                                    _shooter switchMove "";
                                    _shooter doWatch _target;
                                    _shooter doTarget _target;
                                };
                                time > _gap || {!alive _shooter}
                            };
                        };
                    };
                };
            };
        } forEach ["forceWeaponFire", "doFire", "fireAtTarget"];
    } else {
        if (_debug) then {
            diag_log format ["RW %1: %2 signal never elevated (pitch %3), no shot.", _label, _shooter, round (call _fnc_pitch)];
        };
    };

    private _rounds = call _fnc_rounds;
    _shooter removeEventHandler ["Fired", _firedHandler];
    deleteVehicle _target;
    if (!isNull _targetGroup) then { deleteGroup _targetGroup };
    _shooter doTarget objNull;
    _shooter doWatch objNull;
    _shooter enableAI "FSM";
    _shooter setCombatBehaviour _shooterBehaviour;
    _group setBehaviour _groupBehaviour;
    if (_rounds > 0) then { _group setVariable ["RW_tracker_lastSignal", time] };
    _group setVariable ["RW_tracker_signalShot", false];

    if (_debug) then { diag_log format ["RW %1: %2 fired %3 signal rounds, last method %4.", _label, _shooter, _rounds, _method] };
};
