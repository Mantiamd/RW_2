/*
    Sets up one Reinforcements zone and starts its detection loop. Server only.

    This is not a spawnScheduler trigger. The zone reacts to a reinforcement-side unit inside it knowing about the
    trigger side, wherever that group is, rather than to the trigger side entering the radius. One detection
    disarms it. A failed chance roll disarms it too, and so does a destroyed Destroy Comms site in reach.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Reinforcements"] call RW_fnc_claimId) exitWith {};

if (isNil "RW_rf_cooldowns") then { RW_rf_cooldowns = createHashMap };
if (isNil "RW_rf_groups") then { RW_rf_groups = [] };

private _zone = createHashMapFromArray [
    ["id", _id],
    ["pos", _pos],
    ["triggered", _settings get "triggered"],
    // The Destroy Comms ID that silenced the zone, or "" while it can still call for help.
    ["commsCut", ""],
    ["wave", 0],
    ["groupsSpawned", 0],
    ["dogs", 0],
    ["dogsKilled", 0],
    ["gaveUp", 0],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["groups", []],
    ["partySeq", 0],
    // The shared dog killed handler reports through this.
    ["report", RW_fnc_rfReport]
];
[_zone] call RW_fnc_rfReport;

private _debug = _settings get "debug";
if (_debug) then {
    diag_log format ["RW Reinforcements '%1': zone at grid %2, radius %3 m.", _id, [_pos] call RW_fnc_posToGrid, _settings get "triggerRadius"];
    [_id, [["circle", _pos, _settings get "triggerRadius", "ColorRed"]]] call RW_fnc_dbDraw;
};

if (_zone get "triggered") exitWith {
    if (_debug) then {
        diag_log format ["RW Reinforcements '%1': imported already triggered, so it stays disarmed.", _id];
    };
};

[_zone, _settings] spawn {
    params ["_zone", "_settings"];

    private _id = _zone get "id";
    private _pos = _zone get "pos";
    private _debug = _settings get "debug";
    private _sideKeys = ["east", "west", "independent", "civilian"];
    private _sides = [east, west, independent, civilian];
    private _ownSide = _sides select (_sideKeys find (_settings get "targetSide"));
    private _huntSide = _sides select (_sideKeys find (_settings get "triggerSide"));
    private _radius = _settings get "triggerRadius";
    private _height = _settings get "triggerHeight";
    private _threshold = _settings get "detectionThreshold";

    // Staggered so several zones do not sweep on the same frames.
    sleep (5 + random 4);

    private _fnc_parties = {
        RW_rf_groups = RW_rf_groups select { !isNull _x && {(units _x) findIf { alive _x } != -1} };
        private _ids = [];
        {
            private _party = _x getVariable ["RW_rf_party", ""];
            if (_party != "" && {!(_party in _ids)}) then { _ids pushBack _party };
        } forEach RW_rf_groups;
        count _ids
    };

    while {!(_zone get "triggered")} do {
        if ([_zone, _settings] call RW_fnc_rfCommsCut) exitWith {};

        // Keys are groupId strings. A hashmap cannot hold a group, and a deleted group cannot be tested from the key, so entries just expire.
        {
            if (serverTime - (RW_rf_cooldowns getOrDefault [_x, 0]) > 600) then { RW_rf_cooldowns deleteAt _x };
        } forEach (keys RW_rf_cooldowns);

        private _detectors = (_pos nearEntities [["CAManBase"], _radius]) select {
            alive _x && {(side group _x) isEqualTo _ownSide} && {((getPosATL _x) select 2) <= _height}
        };

        // The hunted group can be anywhere under the height, not only inside the radius.
        private _prey = [];
        {
            if ((side _x) isEqualTo _huntSide) then {
                {
                    if (alive _x && {((getPosATL _x) select 2) <= _height} && {!(_x getVariable ["RW_cd_disguised", false])}) then { _prey pushBack _x };
                } forEach units _x;
            };
        } forEach allGroups;

        private _found = false;
        {
            private _detector = _x;
            if (_found) exitWith {};
            {
                if (_found) exitWith {};
                if ((_detector knowsAbout _x) < _threshold) then { continue };

                private _targetGroup = group _x;
                private _cooldownKey = groupId _targetGroup;
                private _last = RW_rf_cooldowns getOrDefault [_cooldownKey, -1e7];
                private _cooling = (serverTime - _last) < (_settings get "groupCooldown");
                private _full = (call _fnc_parties) >= (_settings get "partyCap");
                if (_cooling || _full) exitWith {
                    if (_debug) then {
                        diag_log format ["RW Reinforcements '%1': %2 spotted but the zone stays armed (cooldown %3, cap %4).",
                            _id, _targetGroup, _cooling, _full];
                    };
                };

                _found = true;
                _zone set ["triggered", true];
                [_zone] call RW_fnc_rfReport;

                if (random 100 >= (_settings get "chance")) exitWith {
                    if (_debug) then {
                        diag_log format ["RW Reinforcements '%1': detection failed the chance roll, so no party spawns.", _id];
                    };
                };

                RW_rf_cooldowns set [_cooldownKey, serverTime];
                private _anchor = getPosATL _detector;
                private _dir = _anchor getDir (getPosATL _x);
                if (_debug) then {
                    diag_log format ["RW Reinforcements '%1': %2 spotted %3.", _id, _detector, _targetGroup];
                };
                [_zone, _settings, _anchor, _dir, _targetGroup, 1, ""] spawn RW_fnc_rfSpawn;
            } forEach _prey;
        } forEach _detectors;

        if !(_zone get "triggered") then { sleep (4 + random 2) };
    };

    if (_debug) then {
        diag_log format ["RW Reinforcements '%1': detection ended.", _id];
    };
};
