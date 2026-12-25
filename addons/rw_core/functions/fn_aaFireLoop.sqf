/*
    Fires a gun's scripted bursts while its state is BLINDFIRE or AIMEDFIRE; RW_fnc_aaGunTick owns the state and
    this loop owns the shooting. Each cycle: aim, wait for the barrel to line up, fire a burst, pause. Spawned
    (it sleeps). Server only.

    While it runs, the gunner's own targeting is off and the group is on hold fire (BLUE), so only the script's
    fire command shoots. The loop that still owns the gun puts them back when it ends. Two guns can share a group,
    so the group keeps its own mode and the list of guns holding it, and gets the mode back from the last of them.
    Each loop takes a generation number on the gun and stops as soon as a newer one exists, because two loops on
    one gun would fight over the turret.
*/
params [["_gun", objNull, [objNull]]];

private _s = RW_aa_settings;
private _info = [_gun] call RW_fnc_aaGunInfo;
private _weapon = _info get "weapon";
private _gunner = gunner _gun;

private _fnc_log = {
    if (_s get "debug") then { diag_log format ["RW Smarter AA: %1 at grid %2 %3", typeOf _gun, [getPosATL _gun] call RW_fnc_posToGrid, _this] };
};

if (_weapon == "" || {isNull _gunner}) exitWith {
    // Parked in PREPPED so the gun tick re-decides next second instead of waiting on a loop that never ran.
    _gun setVariable ["RW_aa_state", "PREPPED"];
    "has no weapon or gunner, so it cannot script fire." call _fnc_log;
};

private _generation = (_gun getVariable ["RW_aa_generation", 0]) + 1;
_gun setVariable ["RW_aa_generation", _generation];
private _fnc_active = {
    ((_gun getVariable ["RW_aa_state", ""]) in ["BLINDFIRE", "AIMEDFIRE"])
    && {(_gun getVariable ["RW_aa_generation", 0]) == _generation}
};

// Saved only while no gun holds the group, so an overlapping loop or a second gun can never save BLUE as the mode to
// restore.
private _group = group _gunner;
private _holding = (_group getVariable ["RW_aa_holding", []]) select { !isNull _x };
if (_holding isEqualTo []) then { _group setVariable ["RW_aa_prevMode", combatMode _group] };
_holding pushBackUnique _gun;
_group setVariable ["RW_aa_holding", _holding];
_gunner disableAI "AUTOTARGET";
_gunner disableAI "TARGET";
_group setCombatMode "BLUE";

// doWatch on a position does not turn a static turret but watching an object does, so the gunner watches a helper
// moved onto each aim point. Local, because only the server's AI needs it.
private _helper = (["Sign_Sphere10cm_F", "Sign_Sphere100cm_F"] select (_s get "debug")) createVehicleLocal [0, 0, 0];

private _ray = [0, 0, 1];
private _fnc_aim = {
    params ["_target", "_rounds"];
    private _aim = [_gun, _target, (_rounds * (_s get "shotInterval")) / 2] call RW_fnc_aaSolution;
    private _eye = eyePos _gunner;
    _ray = _aim vectorDiff _eye;
    _helper setPosASL (_eye vectorAdd (_ray vectorMultiply 0.9));
    _gunner doWatch _helper;
};

while { (call _fnc_active) && {alive _gun} && {(gunner _gun) isEqualTo _gunner} && {alive _gunner} } do {
    private _target = _gun getVariable ["RW_aa_target", objNull];
    if (isNull _target || {!alive _target}) exitWith {};

    private _rounds = (_s get "burstMin") + floor random ((_s get "burstMax") - (_s get "burstMin") + 1);
    [_target, _rounds] call _fnc_aim;

    // The aim point is refreshed while waiting, because a fast crossing target pulls the bearing away faster than
    // the turret turns and a fixed point would never line up.
    private _deadline = time + (_s get "alignTimeout");
    private _nextAim = time + 1.5;
    private _angle = 180;
    while { _angle > (_s get "alignTolerance") && {time < _deadline} && {call _fnc_active} } do {
        sleep 0.2;
        if (time >= _nextAim && {alive _target}) then {
            _nextAim = time + 1.5;
            [_target, _rounds] call _fnc_aim;
        };
        _angle = acos (((_gun weaponDirection _weapon) vectorCos _ray) max -1 min 1);
    };
    if !(call _fnc_active) exitWith {};

    // A rushed, slightly-off burst beats silence.
    if (_angle <= (_s get "alignTolerance") * 3) then {
        _gun setVariable ["RW_aa_burstActive", true];
        for "_i" from 1 to _rounds do {
            if (!(call _fnc_active) || {!someAmmo _gun}) exitWith {};
            _gun fire _weapon;
            sleep (_s get "shotInterval");
        };
        // Lets the last round's Fired handler run before scripted shots stop being told apart.
        sleep 0.3;
        _gun setVariable ["RW_aa_burstActive", false];
        format ["%1 burst of %2 at %3 (%4 m, %5 degrees off).", _gun getVariable ["RW_aa_state", ""], _rounds,
            typeOf _target, round (_gun distance _target), _angle toFixed 1] call _fnc_log;
    } else {
        format ["skipped a burst, turret %1 degrees off.", round _angle] call _fnc_log;
    };

    private _pauseEnd = time + (_s get "pauseMin") + random ((_s get "pauseMax") - (_s get "pauseMin"));
    while { time < _pauseEnd && {call _fnc_active} } do { sleep 0.5 };
};

deleteVehicle _helper;

private _owner = (_gun getVariable ["RW_aa_generation", 0]) == _generation;
// A newer loop on this gun keeps the hold, unless its gunner is from another group. A deleted gun holds nothing.
if (!isNull _group && {_owner || {isNull _gun} || {group gunner _gun isNotEqualTo _group}}) then {
    private _left = (_group getVariable ["RW_aa_holding", []]) select { !isNull _x && {_x isNotEqualTo _gun} };
    _group setVariable ["RW_aa_holding", _left];
    private _prevMode = _group getVariable ["RW_aa_prevMode", ""];
    if (_left isEqualTo [] && {_prevMode != ""}) then {
        _group setCombatMode _prevMode;
        _group setVariable ["RW_aa_prevMode", nil];
    };
};

if (_owner) then {
    _gun setVariable ["RW_aa_burstActive", false];
    if (!isNull _gunner && {alive _gunner}) then {
        _gunner enableAI "AUTOTARGET";
        _gunner enableAI "TARGET";
    };
    // A loop that ended on its own (target lost, gunner replaced) hands the decision back to the gun tick.
    if ((_gun getVariable ["RW_aa_state", ""]) in ["BLINDFIRE", "AIMEDFIRE"]) then { _gun setVariable ["RW_aa_state", "PREPPED"] };
};
