/*
    Starts contact tracking for the groups a module just spawned, so its result reports where it met the enemy.
    Any OPFOR system that reports to the commander calls this once per spawn. It:
      - records a "detected" contact when a group knows about an enemy, at most once per minimum gap per module
        so one engagement doesn't fill the list;
      - counts "enemyKilled" when a unit of one of the groups kills a unit of the enemy side.
    Losses are recorded by the module's own Killed handler with RW_fnc_recordContact.
    _tracked is the module's result map (id, detected, enemyKilled, contacts). _settings supplies triggerSide (the
    enemy side), detectionThreshold, detectAi and debug. _report is called with [_tracked] after each change.
    Server only.
*/
params [
    ["_tracked", createHashMap, [createHashMap]],
    ["_groups", [], [[]]],
    ["_settings", createHashMap, [createHashMap]],
    ["_report", {}, [{}]]
];

if (!isServer) exitWith {};

private _minGap = 180;
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));

_tracked set ["enemySide", _side];
_tracked set ["report", _report];

// Every system that tracks contacts passes its groups here, so this tags their men and vehicles for the air and
// prisoner results in one place. The crews are already mounted when the spawners call this.
[_tracked getOrDefault ["id", ""], _groups] call RW_fnc_tagFrom;

// One handler for every module: a kill is credited by looking up the killer's group. The victims are enemy units
// the module never spawned, so there is no per-unit Killed handler to hang the count on.
if (isNil "RW_contacts_killHandler") then {
    RW_contacts_killHandler = addMissionEventHandler ["EntityKilled", {
        params ["_victim", "_killer", "_instigator"];

        if !(_victim isKindOf "CAManBase") exitWith {};

        // The instigator is the gunner or driver when a vehicle does the killing.
        private _shooter = [_instigator, _killer] select (isNull _instigator);
        if (isNull _shooter) exitWith {};
        if !(_shooter isKindOf "CAManBase") then { _shooter = effectiveCommander _shooter };

        private _tracked = (group _shooter) getVariable "RW_contacts_tracked";
        if (isNil "_tracked") exitWith {};

        // The group is still intact when the event fires, which side needs because a dead unit reports as civilian.
        if !((side group _victim) isEqualTo (_tracked get "enemySide")) exitWith {};

        _tracked set ["enemyKilled", (_tracked getOrDefault ["enemyKilled", 0]) + 1];
        [_tracked] call (_tracked get "report");
    }];
};

{
    _x setVariable ["RW_contacts_tracked", _tracked];
    // A logistics load passes its groups again when it takes on more men, and one check per group is enough.
    if (_x getVariable ["RW_contacts_watched", false]) then { continue };
    _x setVariable ["RW_contacts_watched", true];

    // Checked every few seconds rather than every frame because the result only feeds the export.
    [{
        params ["_args", "_handle"];
        _args params ["_group", "_tracked", "_side", "_threshold", "_detectAi", "_minGap", "_debug"];

        if (isNull _group || {(units _group) findIf { alive _x } == -1}) exitWith {
            [_handle] call CBA_fnc_removePerFrameHandler;
        };
        // Handcuffed men still know what they see, but they report to nobody.
        if !([_group] call RW_fnc_groupActive) exitWith {};

        // The gap is shared by every group of the module, so two squads seeing the same enemy log it once.
        private _last = _tracked getOrDefault ["lastDetection", -1];
        if (_last >= 0 && {(time - _last) < _minGap}) exitWith {};

        // Scanning all units costs more than scanning players, which is why AI detection is an option.
        // Tracker signal shots aim at a short-lived invisible enemy in the sky, which is not a real contact.
        // A Covert Disguise player passes as a civilian, so seeing him is not a contact either.
        private _enemies = (if (_detectAi) then { allUnits } else { allPlayers }) select {
            alive _x && {(side group _x) isEqualTo _side} && {!(_x getVariable ["RW_signalTarget", false])}
            && {!(_x getVariable ["RW_cd_disguised", false])}
        };

        // The nearest seen enemy is the best guess at where the contact is.
        private _best = objNull;
        private _bestDistance = 1e10;
        {
            if ((_group knowsAbout _x) >= _threshold) then {
                private _distance = _x distance2D (leader _group);
                if (_distance < _bestDistance) then {
                    _best = _x;
                    _bestDistance = _distance;
                };
            };
        } forEach _enemies;
        if (isNull _best) exitWith {};

        _tracked set ["detected", true];
        _tracked set ["lastDetection", time];
        [_tracked, "detected", getPosATL _best] call RW_fnc_recordContact;
        [_tracked] call (_tracked get "report");

        if (_debug) then {
            diag_log format ["RW Contact '%1': detected %2 at grid %3.", _tracked get "id", name _best, [getPosATL _best] call RW_fnc_posToGrid];
        };
    }, 5, [_x, _tracked, _side, _settings get "detectionThreshold", _settings get "detectAi", _minGap, _settings get "debug"]] call CBA_fnc_addPerFrameHandler;
} forEach _groups;
