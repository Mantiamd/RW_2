/*
    Probe for tools\test-run.ps1 -Mode probe (single player or -Dedicated): does Ignore Aircraft (RW_Test's module,
    side east, ignore height 30 m, ignore speed 60 km/h) keep an NVA group from shooting at a hostile helicopter
    that is high or fast, let it shoot when the helicopter is low and slow, and leave an exempt group alone?
    1. Turns the module's debug on live and makes the exempt list the class of group B.
    2. Spawns two NVA groups 25 m apart on open ground 500-900 m from the test player: A (six riflemen, covered by
       the module) and B (six of one class, exempt). Counts every shot each group fires.
    3. A BLUFOR AH-6 (armed, so the AI rate it a threat; can't be hurt; careless and holding fire) circles the
       groups in three phases of 100 s: high (100 m, 150 km/h, 300 m out), fast and low (20 m, full speed, 400 m
       out), low and slow (12 m, 20 km/h, 60 m out), then pinned (held still at 12 m, 40 m out). A loiter waypoint overrides flyInHeight and limitSpeed (run
       probe_ignoreair_ded1 stayed at 100 m and 240 km/h throughout), so the pilot gets a doMove to the next point
       on the circle every 4 s instead. Each group is told about the helicopter at the start of each phase. Every 10 s logs the helicopter's height and speed,
       whether the module has it as ignored, and per group: shots this phase, knowsAbout, ignored targets,
       behaviour.
    Expected: A fires no shots in the high and fast phases and fires once the helicopter is below 24 m and slow
    (the pinned phase; the AI pilot stays near 60 m in the low and slow one); B may fire in any
    phase; the "RW Ignore Aircraft: ... is ignored / a target again" debug lines in the RPT follow the phases.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
player setCaptive true;
player allowDamage false;

if (isNil "RW_ia_settings") exitWith { "Ignore Aircraft is not running in this mission (RW_ia_settings is nil)" call _log };
private _classA = ["vn_o_men_nva_01", "vn_o_men_nva_02", "vn_o_men_nva_03", "vn_o_men_nva_04", "vn_o_men_nva_05", "vn_o_men_nva_06"];
private _classB = "vn_o_men_nva_33";
private _heliClass = "B_Heli_Light_01_dynamicLoadout_F";
{ format ["class %1 exists %2", _x, isClass (configFile >> "CfgVehicles" >> _x)] call _log } forEach (_classA + [_classB, _heliClass]);
RW_ia_settings set ["debug", true];
RW_ia_settings set ["exemptClassnames", [toLower _classB]];
format ["settings: side %1, height %2, speed %3, exempt %4, restoreBehaviour %5", RW_ia_side, RW_ia_settings get "ignoreHeight",
    RW_ia_settings get "ignoreSpeed", RW_ia_settings get "exemptClassnames", RW_ia_settings get "restoreBehaviour"] call _log;

// 2. The two groups.
private _hub = getPosATL player;
private _center = [_hub, 500, 900, 10, 0, 0.15, 0] call BIS_fnc_findSafePos;
_center = [_center select 0, _center select 1, 0];
format ["groups at %1, %2 m from the player", [_center] call RW_fnc_posToGrid, round (_hub distance2D _center)] call _log;
private _fnc_group = {
    params ["_classes", "_pos", "_name"];
    private _grp = createGroup [east, true];
    { private _u = _grp createUnit [_x, _pos, [], 6, "NONE"]; _u setVariable ["RWP_group", _name] } forEach _classes;
    _grp enableDynamicSimulation false;
    _grp setBehaviour "AWARE";
    _grp setCombatMode "RED";
    _grp setVariable ["RWP_shots", 0];
    {
        _x addEventHandler ["Fired", { params ["_unit"]; private _g = group _unit; _g setVariable ["RWP_shots", (_g getVariable ["RWP_shots", 0]) + 1] }];
        _x allowDamage false;
    } forEach units _grp;
    _grp
};
private _grpA = [_classA, _center, "A"] call _fnc_group;
private _grpB = [[_classB, _classB, _classB, _classB, _classB, _classB], _center getPos [25, 90], "B"] call _fnc_group;
format ["group A %1 (%2 units, exempt %3), group B %4 (%5 units, exempt %6)", _grpA, count units _grpA, [_grpA] call RW_fnc_iaExempt,
    _grpB, count units _grpB, [_grpB] call RW_fnc_iaExempt] call _log;

// 3. The helicopter.
private _heli = createVehicle [_heliClass, _center getPos [1500, 200], [], 0, "FLY"];
_heli setPosATL ((getPosATL _heli) vectorAdd [0, 0, 100]);
private _crewGroup = createVehicleCrew _heli;
_heli allowDamage false;
{ _x allowDamage false } forEach crew _heli;
_crewGroup setBehaviour "CARELESS";
_crewGroup setCombatMode "BLUE";
format ["helicopter %1, side %2, crew %3", typeOf _heli, side _heli, count crew _heli] call _log;
// The pilot steers to the next point on a circle around the groups every 4 s; RWP_ia_phase is [height, km/h, radius].
RWP_ia_phase = [100, 150, 300];
RWP_ia_run = true;
[_heli, _center] spawn {
    params ["_heli", "_center"];
    private _angle = 0;
    while { RWP_ia_run && {alive _heli} } do {
        RWP_ia_phase params ["_height", "_speed", "_radius"];
        // Each step moves the target far enough along the circle to keep the helicopter moving at that speed.
        _angle = _angle + ((_speed / 3.6) * 4 / (_radius max 30)) * 57.3 * 1.5;
        private _point = _center getPos [_radius, _angle];
        _heli flyInHeight _height;
        _heli limitSpeed _speed;
        (driver _heli) doMove _point;
        sleep 4;
    };
};

private _fnc_status = {
    params ["_phase", "_t"];
    private _parts = [_grpA, _grpB] apply {
        format ["%1: shots %2, knowsAbout %3, ignoring %4, behaviour %5", (units _x) select 0 getVariable ["RWP_group", "?"], _x getVariable ["RWP_shots", 0],
            (_x knowsAbout _heli) toFixed 1, count (_x getVariable ["RW_ia_applied", []]), combatBehaviour _x]
    };
    format ["%1 %2 s: heli %3 m, %4 km/h, %5 m from groups, ignored %6 | %7", _phase, _t, round ((getPos _heli) select 2), round speed _heli,
        round (_heli distance2D _center), _heli getVariable ["RW_ia_ignored", false], _parts joinString " | "] call _log;
};

// Gets the helicopter close before the first phase is timed.
private _t0 = time;
waitUntil { sleep 2; _heli distance2D _center < 400 || {time - _t0 > 90} };
format ["helicopter within %1 m of the groups after %2 s", round (_heli distance2D _center), round (time - _t0)] call _log;

{
    _x params ["_phase", "_height", "_speed", "_radius"];
    RWP_ia_phase = [_height, _speed, _radius];
    // The AI pilot won't hover below about 60 m near enemies (run probe_ignoreair_ded2), so the last phase pins
    // the helicopter at 12 m, still, 40 m from the groups.
    if (_phase == "pinned") then {
        RWP_ia_run = false;
        [_heli, _center getPos [40, 200]] spawn {
            params ["_heli", "_spot"];
            RWP_ia_pin = true;
            while { RWP_ia_pin && {alive _heli} } do {
                _heli setPosATL [_spot select 0, _spot select 1, 12];
                _heli setVelocity [0, 0, 0];
                sleep 0.5;
            };
        };
    };
    { _x setVariable ["RWP_shots", 0]; _x reveal [_heli, 4] } forEach [_grpA, _grpB];
    format ["phase %1: flyInHeight %2, speed limit %3 km/h, circle %4 m", _phase, _height, _speed, _radius] call _log;
    for "_s" from 10 to 100 step 10 do {
        sleep 10;
        if (_s == 50) then { { _x reveal [_heli, 4] } forEach [_grpA, _grpB] };
        [_phase, _s] call _fnc_status;
    };
    format ["phase %1 RESULT: group A fired %2, group B fired %3", _phase, _grpA getVariable ["RWP_shots", 0], _grpB getVariable ["RWP_shots", 0]] call _log;
} forEach [["high", 100, 150, 300], ["fast", 20, 300, 400], ["lowslow", 12, 20, 60], ["pinned", 12, 0, 40]];
RWP_ia_run = false;
RWP_ia_pin = false;

{ deleteVehicle _x } forEach (crew _heli + [_heli] + units _grpA + units _grpB);
"done" call _log;
