/*
    Spawns a Brightlight objective's downed pilot at _pilotPos and watches him until he is extracted or dead, updating
    the objective's status, progress and "pilotState" ("free", "restrained", "extracted" or "dead"). Server only.

    Deviation: the pilot does not use RW_fnc_objectiveCaptive, because that pins its person in place and the pilot
    must crawl away from enemies. The extraction check and its credit follow it: he is extracted once handcuffed
    inside any Home Base turn-in cylinder.

    He spawns without headgear, facewear, a backpack, guns or throwables apart from one purple smoke, crouched or prone, and never fights.
    While free, he crawls away from any defender-side AI within the evade radius, and every time the smoke delay passes
    he throws a smoke if he still carries his. Progress is staged: 0 of 2 while
    free, 1 of 2 while handcuffed, 2 of 2 once extracted.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_pilotPos", [], [[]]]];

if (!isServer) exitWith {};

private _person = _settings get "pilot";
private _sides = ["east", "west", "independent", "civilian"];
private _group = createGroup [[east, west, independent, civilian] select (_sides find (_settings get "pilotSide")), true];
private _unit = _group createUnit [_person get "class", _pilotPos, [], 0, "CAN_COLLIDE"];
_unit setPosATL _pilotPos;
// Logged for replay checks, but not tagged with RW_fnc_tagFrom: the air and prisoner results must not count him.
[_objective getOrDefault ["id", ""], [_unit]] call RW_fnc_tagLog;
_unit setDir random 360;

removeHeadgear _unit;
removeGoggles _unit;
removeBackpack _unit;
{ _unit removeWeapon _x } forEach ([primaryWeapon _unit, handgunWeapon _unit, secondaryWeapon _unit] select { _x isNotEqualTo "" });
private _throw = configFile >> "CfgWeapons" >> "Throw";
private _throwables = [];
{ _throwables append ((getArray (_throw >> _x >> "magazines")) apply { toLower _x }) } forEach getArray (_throw >> "muzzles");
{ _unit removeMagazines _x } forEach ((magazinesAmmoFull _unit) apply { _x select 0 } select { toLower _x in _throwables });
if ((_settings get "smokeClass") isNotEqualTo "") then { _unit addMagazine (_settings get "smokeClass") };

_group setBehaviour "CARELESS";
_group setCombatMode "BLUE";
_unit allowFleeing 0;
{ _unit disableAI _x } forEach ["TARGET", "AUTOTARGET"];
_unit setUnitPos (selectRandom ["MIDDLE", "DOWN"]);
if (_settings get "dynamicSimulation") then { _group enableDynamicSimulation true };

// Name, face and voice reach every machine, including players who join later. The JIP entry is keyed to the unit, so
// it is dropped when the unit is deleted. Empty values keep the unit's own.
if ([_person get "name", _person get "face", _person get "speaker"] findIf { _x isNotEqualTo "" } != -1) then {
    [_unit, _person get "name", _person get "face", _person get "speaker"] remoteExec ["RW_fnc_objectiveIdentity", 0, _unit];
};
if ((_person get "name") isEqualTo "") then { _objective set ["pilotName", name _unit] };
_objective set ["pilotState", "free"];
_objective set ["pilotUnit", _unit];
if (isNil "RW_bl_objectives") then { RW_bl_objectives = [] };
RW_bl_objectives pushBack _objective;

private _debug = _settings get "debug";
private _pilotOwner = format ["%1 pilot", _objective get "id"];

private _fnc_state = {
    params ["_objective", "_state", "_by", "_debug"];
    _objective set ["pilotState", _state];
    if (_debug) then { diag_log format ["RW Brightlight '%1': pilot is %2.", _objective get "id", _state] };
    switch (_state) do {
        case "extracted": { [_objective, _by] call RW_fnc_objectiveComplete };
        case "dead": {
            _objective set ["status", "failed"];
            _objective set ["killedBy", _by];
            [_objective] call RW_fnc_blReport;
        };
        default {
            _objective set ["progress", [[0, 2], [1, 2]] select (_state == "restrained")];
            [_objective] call RW_fnc_blReport;
        };
    };
};

// Killed fires where the unit is local. Being escorted or loaded into a vehicle doesn't move him off the server.
_unit setVariable ["RW_bl_pilot", [_objective, _fnc_state, _debug, _pilotOwner]];
_unit addEventHandler ["Killed", {
    params ["_unit", "_killer", "_instigator"];
    (_unit getVariable "RW_bl_pilot") params ["_objective", "_fnc_state", "_debug", "_pilotOwner"];
    if ((_objective get "pilotState") == "extracted") exitWith {};

    // The instigator is the gunner or driver when a vehicle does the killing.
    private _shooter = [_instigator, _killer] select (isNull _instigator);
    if (!isNull _shooter && {!(_shooter isKindOf "CAManBase")}) then { _shooter = effectiveCommander _shooter };
    [_objective, "dead", ["", groupId group _shooter] select (isPlayer _shooter), _debug] call _fnc_state;
    if (_debug) then { [_pilotOwner, []] call RW_fnc_dbDraw };
}];

// Checked every 2 s rather than every frame: the AI needs seconds to crawl anywhere, and the result only feeds the
// export.
[{
    params ["_args", "_handle"];
    _args params ["_unit", "_objective", "_fnc_state", "_debug", "_pilotOwner", "_enemySide", "_rescueSide", "_evadeRadius", "_lastDir",
        "_smokeAt", "_smokeClass", "_smokeAmmo", "_smokeEvery"];

    if (isNull _unit || {!alive _unit} || {(_objective get "pilotState") in ["extracted", "dead"]}) exitWith {
        [_handle] call CBA_fnc_removePerFrameHandler;
        if (_debug) then { [_pilotOwner, []] call RW_fnc_dbDraw };
    };

    if (_debug) then {
        [_pilotOwner, [["icon", getPosATL _unit, "mil_triangle", "ColorBlue", format ["%1 pilot: %2", _objective get "id", _objective get "pilotState"]]]] call RW_fnc_dbDraw;
    };

    private _restrained = _unit getVariable ["ace_captives_isHandcuffed", false];
    private _state = ["free", "restrained"] select _restrained;
    if (_state != (_objective get "pilotState")) then {
        // ACE plays the handcuffed animation, which a forced stance would fight while he is escorted.
        if (_restrained) then { _unit setUnitPos "AUTO" };
        [_objective, _state, "", _debug] call _fnc_state;
    };

    if (!_restrained) exitWith {
        // The grenade is spawned rather than thrown, because a frozen or prone AI may never complete a throw. He
        // throws again every smoke delay and keeps the one he carries, so a player who takes it stops his smokes. A
        // smoke that falls due while he is handcuffed waits until he is free.
        if (_smokeAt >= 0 && {time >= _smokeAt}) then {
            if !(_smokeClass in magazines _unit) exitWith { _args set [9, -1] };
            _args set [9, time + _smokeEvery];

            private _smokePos = _unit getPos [3 + random 2, random 360];
            if (surfaceIsWater _smokePos) then { _smokePos = _unit getPos [1, random 360] };
            _smokePos set [2, 0.3];
            createVehicle [_smokeAmmo, _smokePos, [], 0, "CAN_COLLIDE"];
            _objective set ["smokeCount", (_objective getOrDefault ["smokeCount", 0]) + 1];

            private _hours = floor dayTime;
            private _minutes = floor ((dayTime - _hours) * 60);
            private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };
            _objective set ["smokeThrown", [
                ["grid", [_smokePos] call RW_fnc_posToGrid],
                ["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]],
                ["seconds", round time]
            ]];
            [_objective] call RW_fnc_blReport;
            if (_debug) then {
                diag_log format ["RW Brightlight '%1': pilot threw smoke %2 at grid %3.", _objective get "id", _objective get "smokeCount", [_smokePos] call RW_fnc_posToGrid];
            };
        };

        if (_evadeRadius <= 0) exitWith {};
        private _threats = (_unit nearEntities ["CAManBase", _evadeRadius]) select {
            alive _x && {!isPlayer _x} && {(side group _x) isEqualTo _enemySide}
        };
        if (_threats isEqualTo []) exitWith {};

        private _centre = [0, 0, 0];
        { _centre = _centre vectorAdd (getPosATL _x) } forEach _threats;
        _centre = _centre vectorMultiply (1 / count _threats);
        private _away = _centre getDir _unit;

        // A new order only once he has arrived or the threat has swung round, so he isn't re-ordered every check.
        private _turned = _lastDir < 0 || {abs (((_away - _lastDir) + 540) % 360 - 180) > 45};
        if (!_turned && {!unitReady _unit}) exitWith {};

        private _dest = [];
        {
            private _try = _unit getPos [40, _away + _x];
            if (!surfaceIsWater _try && {[_try] call RW_fnc_hbOutside}) exitWith { _dest = _try };
        } forEach [0, 30, -30, 60, -60, 90, -90];
        if (_dest isEqualTo []) exitWith {};

        _args set [8, _away];
        _unit setUnitPos "DOWN";
        _unit doMove _dest;
    };

    private _unitPos = getPosATL _unit;
    private _inside = (missionNamespace getVariable ["RW_hb_areas", []]) findIf {
        _x params ["", "_centre", "_radius", "", "_height"];
        [_unitPos, _centre, _radius, _height] call RW_fnc_hbContains
    } != -1;
    if (!_inside) exitWith {};

    // Credit the escort, then the vehicle's commander, then the nearest player of the rescuing side.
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
            } forEach (allPlayers select { alive _x && {(side group _x) isEqualTo _rescueSide} });
        };
    };

    [_handle] call CBA_fnc_removePerFrameHandler;
    if (_debug) then { [_pilotOwner, []] call RW_fnc_dbDraw };
    [_objective, "extracted", ["", groupId group _by] select (!isNull _by), _debug] call _fnc_state;
}, 2, [
    _unit, _objective, _fnc_state, _debug, _pilotOwner,
    [east, west, independent, civilian] select (_sides find (_settings get "defenderSide")),
    [east, west, independent, civilian] select (_sides find (_settings get "triggerSide")),
    _settings get "evadeRadius",
    -1,
    [-1, time + (_settings get "smokeDelay") * 60] select ((_settings get "smokeDelay") > 0 && {(_settings get "smokeAmmo") isNotEqualTo ""}),
    _settings get "smokeClass",
    _settings get "smokeAmmo",
    (_settings get "smokeDelay") * 60
]] call CBA_fnc_addPerFrameHandler;

if (_debug) then {
    diag_log format ["RW Brightlight '%1': spawned pilot %2 (%3) at grid %4.",
        _objective get "id", _objective get "pilotName", _person get "class", [_pilotPos] call RW_fnc_posToGrid];
};
