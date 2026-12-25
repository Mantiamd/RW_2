/*
    Spawns one person an objective must bring out alive (an HVT or a prisoner) and watches them until they are
    extracted or dead. Server only.

    _captive is a person from RW_fnc_objectivePerson; this sets its "unit", "state" ("free", "restrained",
    "extracted" or "dead"), "killedBy" and "extractedBy" (player group callsigns, or ""). After every state change
    it calls [_objective, _captive] call _onChange, which updates the objective and reports.

    The unit is placed at a position taken out of _positions (so captives sharing a list don't stack), or beside
    _pos when it is empty. It spawns without guns or throwables, and can't walk, aim or flee, so it stays where it
    was put until players move it with ACE. _restrain spawns it handcuffed. It is extracted once it is handcuffed
    and inside any Home Base turn-in cylinder. "triggerSide" is the side of the players who can be credited.
*/
params [
    ["_objective", createHashMap, [createHashMap]],
    ["_captive", createHashMap, [createHashMap]],
    ["_side", civilian, [civilian]],
    ["_positions", [], [[]]],
    ["_pos", [], [[]]],
    ["_restrain", false, [false]],
    ["_settings", createHashMap, [createHashMap]],
    ["_onChange", {}, [{}]]
];

if (!isServer) exitWith {};

// Building positions inside a Home Base exclusion area are dropped in place, because the caller shares this list.
for "_i" from (count _positions - 1) to 0 step -1 do {
    if !([_positions select _i] call RW_fnc_hbOutside) then { _positions deleteAt _i };
};

private _class = _captive get "class";
private _spawnPos = if (_positions isEqualTo []) then {
    // Without a list, beside _pos but clear of anyone already standing there: findEmptyPosition doesn't count a
    // captive placed a moment before, so two prisoners of a site without a composition got the same spot, one inside
    // the other (probe_backendfaces_ded4).
    private _taken = (_pos nearEntities ["CAManBase", 25]) apply { getPosATL _x };
    private _fnc_clear = { params ["_c"]; (_taken findIf { (_x distance2D _c) < 1.5 }) == -1 };
    private _free = _pos findEmptyPosition [2, 15, _class];
    if (_free isNotEqualTo [] && {[_free] call _fnc_clear}) exitWith { _free };
    // Rings 3, 5 and 7 m out, eight spots each, the first one clear of the others.
    private _ring = [];
    for "_i" from 0 to 23 do {
        private _c = _pos getPos [3 + (2 * floor (_i / 8)), (_i * 45) + (floor (_i / 8) * 22.5)];
        if ([_c] call _fnc_clear) exitWith { _ring = _c };
    };
    if (_ring isEqualTo []) then { _ring = _pos getPos [3 + random 5, random 360] };
    _ring
} else {
    _positions deleteAt (floor random count _positions)
};

private _group = createGroup [_side, true];
private _unit = _group createUnit [_class, _spawnPos, [], 0, "CAN_COLLIDE"];
_unit setPosATL _spawnPos;
// Logged for replay checks, but not tagged with RW_fnc_tagFrom: the objective counts its own captives, and the
// air and prisoner results must not count them again.
[_objective getOrDefault ["id", ""], [_unit]] call RW_fnc_tagLog;

private _loadout = _captive get "loadout";
if (_loadout isNotEqualTo []) then {
    // Arsenal templates can carry a baked ACRE radio ID, and two units sharing one ID break each other's radios.
    _loadout = [_loadout] call RW_fnc_rdFilterLoadout;
    _unit setUnitLoadout _loadout;
};

// Captives are disarmed after the loadout so neither the class gear nor a custom loadout arms them. Magazines,
// binoculars and rangefinders stay as loot.
{ _unit removeWeapon _x } forEach ([primaryWeapon _unit, handgunWeapon _unit, secondaryWeapon _unit] select { _x isNotEqualTo "" });
private _throw = configFile >> "CfgWeapons" >> "Throw";
private _throwables = [];
{ _throwables append ((getArray (_throw >> _x >> "magazines")) apply { toLower _x }) } forEach getArray (_throw >> "muzzles");
{ _unit removeMagazines _x } forEach ((magazinesAmmoFull _unit) apply { _x select 0 } select { toLower _x in _throwables });

// ACE escorting and vehicle loading move the unit by attaching it, so it needs no movement AI of its own.
_group setBehaviour "CARELESS";
_unit allowFleeing 0;
{ _unit disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET"];
if (_settings get "dynamicSimulation") then { _group enableDynamicSimulation true };

if ([_captive get "name", _captive get "face", _captive get "speaker"] findIf { _x isNotEqualTo "" } != -1) then {
    // Reaches players who join later too, whatever pose he is put in below.
    [_unit, "RW_fnc_objectiveIdentity", [_captive get "name", _captive get "face", _captive get "speaker"]] call RW_fnc_unitJip;
};

if (_restrain) then {
    // setCaptive keeps the guards from shooting a prisoner whose side they fight.
    _unit setCaptive true;
    // ACE's own handcuffing forces its standing cuffed move back whenever the animation changes, so the sitting
    // pose only holds when the cuffed state is set directly. ACE also handcuffs, in its own way, any new man who
    // already has that state when his InitPost runs. CBA runs that one frame after it has initialized him, and for a
    // class without CBA's event handlers (the Quyet Thang men) that is up to 0.1 s and more after he is made. So the
    // state waits for CBA's mark on him and then for the next frame (probe_latejoin_ded4: one frame alone was too
    // early, and both prisoners stood). After 5 s without the mark it is set anyway.
    _unit setVariable ["RW_captive_settling", true];
    private _fnc_pose = {
        params ["_unit"];
        _unit setVariable ["RW_captive_settling", nil];
        if (!alive _unit) exitWith {};
        _unit setVariable ["ace_captives_isHandcuffed", true, true];
        _unit setVariable ["ACE_captive", true, true];
        // Under ACE's own reason, so taking the handcuffs off clears it as it does for any other prisoner.
        [_unit, "setCaptive", "ace_captives_handcuffed", true] call ace_common_fnc_statusEffect_set;
        _unit disableAI "ANIM";
        _unit setUnitPos "DOWN";
        // Keyed to the unit so the pose change below replaces it for players who join later.
        [_unit, selectRandom [
            "Acts_AidlPsitMstpSsurWnonDnon01",
            "Acts_AidlPsitMstpSsurWnonDnon02",
            "Acts_AidlPsitMstpSsurWnonDnon05"
        ]] remoteExec ["switchMove", 0, _unit];
        _unit setVariable ["RW_captive_posed", true];
    };
    private _fnc_nextFrame = { params ["_unit", "_fnc_pose"]; [_fnc_pose, [_unit]] call CBA_fnc_execNextFrame };
    [
        {
            params ["_unit"];
            // Before the mission has started, CBA keeps the InitPost of everybody until its postInit is done.
            !alive _unit || {(SLX_XEH_MACHINE select 8) && {_unit getVariable ["cba_xeh_isInitialized", false]}}
        },
        _fnc_nextFrame,
        [_unit, _fnc_pose],
        5,
        _fnc_nextFrame
    ] call CBA_fnc_waitUntilAndExecute;
};

_captive set ["unit", _unit];
_captive set ["state", ["free", "restrained"] select _restrain];
_captive set ["killedBy", ""];
_captive set ["extractedBy", ""];

private _debug = _settings get "debug";
private _fnc_log = {
    params ["_objective", "_captive", "_debug"];
    if (_debug) then {
        diag_log format ["RW Objective '%1': %2 (%3) is %4.", _objective get "id", _captive get "name", _captive get "class", _captive get "state"];
    };
};

// Killed fires where the unit is local. Being escorted or loaded into a vehicle doesn't move it off the server.
_unit setVariable ["RW_captive", [_objective, _captive, _onChange, _fnc_log, _debug]];
_unit addEventHandler ["Killed", {
    params ["_unit", "_killer", "_instigator"];
    (_unit getVariable "RW_captive") params ["_objective", "_captive", "_onChange", "_fnc_log", "_debug"];
    // Drop the queued pose, so a player who joins later does not see the body sitting or standing.
    remoteExec ["", _unit];
    if ((_captive get "state") == "extracted") exitWith {};

    // The instigator is the gunner or driver when a vehicle does the killing.
    private _shooter = [_instigator, _killer] select (isNull _instigator);
    if (!isNull _shooter && {!(_shooter isKindOf "CAManBase")}) then { _shooter = effectiveCommander _shooter };

    _captive set ["state", "dead"];
    _captive set ["killedBy", ["", groupId group _shooter] select (isPlayer _shooter)];
    [_objective, _captive, _debug] call _fnc_log;
    [_objective, _captive] call _onChange;
}];

// Checked every 2 s rather than every frame because the result only feeds the export.
[{
    params ["_args", "_handle"];
    _args params ["_unit", "_objective", "_captive", "_onChange", "_fnc_log", "_debug", "_enemySide"];

    if (isNull _unit || {!alive _unit} || {(_captive get "state") in ["extracted", "dead"]}) exitWith {
        [_handle] call CBA_fnc_removePerFrameHandler;
    };

    // Not handcuffed yet, see above. Without this he would be reported free for a moment.
    if (_unit getVariable ["RW_captive_settling", false]) exitWith {};

    private _restrained = _unit getVariable ["ace_captives_isHandcuffed", false];
    private _state = ["free", "restrained"] select _restrained;
    if (_state != (_captive get "state")) then {
        _captive set ["state", _state];
        [_objective, _captive, _debug] call _fnc_log;
        [_objective, _captive] call _onChange;
    };

    // The sitting pose ends once the prisoner is escorted, loaded or uncuffed. An escorted or loaded prisoner
    // stands in ACE's cuffed move, and the JIP entry it replaces keeps late joiners from seeing him sit again.
    if (_unit getVariable ["RW_captive_posed", false]
        && {!isNull attachedTo _unit || {!isNull objectParent _unit} || {!_restrained}}) then {
        _unit setVariable ["RW_captive_posed", false];
        _unit enableAI "ANIM";
        _unit setUnitPos "AUTO";
        [_unit, ["", "ACE_AmovPercMstpScapWnonDnon"] select _restrained] remoteExec ["switchMove", 0, _unit];
        // From here ACE keeps him in the cuffed move, as it does a man players handcuffed themselves. It skips a man
        // who already has the state, so that is cleared on this machine first, as ACE's own InitPost does.
        if (_restrained) then {
            _unit setVariable ["ace_captives_isHandcuffed", false];
            [_unit, true] call ace_captives_fnc_setHandcuffed;
        };
    };

    private _unitPos = getPosATL _unit;
    private _inside = (missionNamespace getVariable ["RW_hb_areas", []]) findIf {
        _x params ["", "_centre", "_radius", "", "_height"];
        [_unitPos, _centre, _radius, _height] call RW_fnc_hbContains
    } != -1;
    if (!_restrained || {!_inside}) exitWith {};

    // Credit the escort, then the vehicle's commander, then the nearest player of the enemy side.
    private _by = objNull;
    private _escort = attachedTo _unit;
    if (isPlayer _escort) then { _by = _escort } else {
        private _vehicle = objectParent _unit;
        private _commander = [effectiveCommander _vehicle, objNull] select (isNull _vehicle);
        if (isPlayer _commander) then { _by = _commander } else {
            private _best = 25;
            {
                private _distance = _x distance _unit;
                if (_distance <= _best) then { _best = _distance; _by = _x };
            } forEach (allPlayers select { alive _x && {(side group _x) isEqualTo _enemySide} });
        };
    };

    _captive set ["state", "extracted"];
    _captive set ["extractedBy", ["", groupId group _by] select (!isNull _by)];
    [_handle] call CBA_fnc_removePerFrameHandler;
    [_objective, _captive, _debug] call _fnc_log;
    [_objective, _captive] call _onChange;
}, 2, [
    _unit, _objective, _captive, _onChange, _fnc_log, _debug,
    [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"))
]] call CBA_fnc_addPerFrameHandler;

if (_debug) then {
    diag_log format ["RW Objective '%1': spawned %2 (%3) at grid %4, %5 positions left.",
        _objective get "id", _captive get "name", _class, [_spawnPos] call RW_fnc_posToGrid, count _positions];
};
