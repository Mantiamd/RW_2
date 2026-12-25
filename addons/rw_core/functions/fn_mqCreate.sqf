/*
    Sets up one Mounted QRF zone and starts its detection loop. Server only.

    This is not a spawnScheduler trigger. The zone reacts to a vehicle-side unit inside it knowing about the
    trigger side, wherever that group is, rather than to the trigger side entering the radius. One detection
    disarms it. A failed chance roll disarms it too. A zone at the response cap, or one whose group is still
    in cooldown, stays armed so a later detection can still send the column.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Mounted QRF"] call RW_fnc_claimId) exitWith {};

if (isNil "RW_mq_cooldowns") then { RW_mq_cooldowns = createHashMap };
RW_mq_cooldownMax = (missionNamespace getVariable ["RW_mq_cooldownMax", 600]) max (_settings get "groupCooldown");
if (isNil "RW_mq_groups") then { RW_mq_groups = [] };

private _zone = createHashMapFromArray [
    ["id", _id],
    ["pos", _pos],
    ["triggered", _settings get "triggered"],
    ["vehiclesSpawned", 0],
    ["vehiclesLost", 0],
    ["dismounted", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["responseSeq", 0],
    ["report", RW_fnc_mqReport]
];
[_zone] call RW_fnc_mqReport;

private _debug = _settings get "debug";
if (_debug) then {
    diag_log format ["RW Mounted QRF '%1': zone at grid %2, radius %3 m.", _id, [_pos] call RW_fnc_posToGrid, _settings get "triggerRadius"];
    [_id, [["circle", _pos, _settings get "triggerRadius", "ColorOrange"]]] call RW_fnc_dbDraw;
};

if (_zone get "triggered") exitWith {
    if (_debug) then {
        diag_log format ["RW Mounted QRF '%1': imported already triggered, so it stays disarmed.", _id];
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

    private _fnc_responses = {
        RW_mq_groups = RW_mq_groups select { !isNull _x && {[_x] call RW_fnc_groupActive} };
        private _ids = [];
        {
            private _response = _x getVariable ["RW_mq_response", ""];
            if (_response != "" && {!(_response in _ids)}) then { _ids pushBack _response };
        } forEach RW_mq_groups;
        count _ids
    };

    while {!(_zone get "triggered")} do {
        // Keys are groupId strings. A hashmap cannot hold a group, and a deleted group cannot be tested from the key, so entries
        // just expire, after the longest cooldown any zone has. The list is shared by all of them.
        {
            if (serverTime - (RW_mq_cooldowns getOrDefault [_x, 0]) > RW_mq_cooldownMax) then { RW_mq_cooldowns deleteAt _x };
        } forEach (keys RW_mq_cooldowns);

        private _detectors = (_pos nearEntities [["CAManBase"], _radius]) select {
            alive _x && {(side group _x) isEqualTo _ownSide} && {((ASLToAGL getPosASL _x) select 2) <= _height}
        };

        // The spotted group can be anywhere under the height, not only inside the radius.
        // Not a tracker's signal shot target, a short-lived invisible unit in the sky (see RW_fnc_trackContacts).
        private _prey = [];
        {
            if ((side _x) isEqualTo _huntSide) then {
                {
                    if (alive _x && {((ASLToAGL getPosASL _x) select 2) <= _height} && {!(_x getVariable ["RW_cd_disguised", false])} && {!(_x getVariable ["RW_signalTarget", false])}) then { _prey pushBack _x };
                } forEach units _x;
            };
        } forEach allGroups;

        private _found = false;
        private _passedOver = [];
        {
            private _detector = _x;
            if (_found) exitWith {};
            {
                if (_found) exitWith {};
                if ((_detector knowsAbout _x) < _threshold) then { continue };

                private _targetGroup = group _x;
                private _cooldownKey = groupId _targetGroup;
                private _last = RW_mq_cooldowns getOrDefault [_cooldownKey, -1e7];
                // A group in its cooldown is passed over, so another group seen at the same time can still set the zone off.
                if ((serverTime - _last) < (_settings get "groupCooldown")) then {
                    if (_debug && {!(_cooldownKey in _passedOver)}) then {
                        diag_log format ["RW Mounted QRF '%1': %2 spotted but is still in its cooldown, so the zone stays armed.", _id, _targetGroup];
                    };
                    _passedOver pushBackUnique _cooldownKey;
                    continue;
                };
                if ((call _fnc_responses) >= (_settings get "responseCap")) exitWith {
                    if (_debug) then {
                        diag_log format ["RW Mounted QRF '%1': %2 spotted but the cap is reached, so the zone stays armed.", _id, _targetGroup];
                    };
                };

                _found = true;
                _zone set ["triggered", true];
                [_zone] call RW_fnc_mqReport;

                if (random 100 >= (_settings get "chance")) exitWith {
                    if (_debug) then {
                        diag_log format ["RW Mounted QRF '%1': detection failed the chance roll, so no column spawns.", _id];
                    };
                };

                private _anchor = getPosATL _detector;
                private _dir = _anchor getDir (getPosATL _x);
                if (_debug) then {
                    diag_log format ["RW Mounted QRF '%1': %2 spotted %3.", _id, _detector, _targetGroup];
                };
                // Cooldown starts only once a column exists, so a zone that found no road leaves the group free for another zone.
                if ([_zone, _settings, _anchor, _dir, _targetGroup] call RW_fnc_mqSpawn) then {
                    RW_mq_cooldowns set [_cooldownKey, serverTime];
                };
            } forEach _prey;
        } forEach _detectors;

        if !(_zone get "triggered") then { sleep (4 + random 2) };
    };

    if (_debug) then {
        diag_log format ["RW Mounted QRF '%1': detection ended.", _id];
    };
};
