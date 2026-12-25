/*
    Spawns the residents of an active village who have no unit yet. Called by RW_fnc_caTick on every pass while the
    village is active, not once, because a resident is held back while a player is close to where he would appear and
    comes out on a later pass. Returns how many were spawned. Server only.

    A resident appears where the clock says he is: in his bed at night (already asleep, nobody walks in the dark),
    otherwise at his job. One group holds the whole village, because Arma allows 144 groups per side and one group
    per resident would use them up. Each resident then moves on his own orders.
*/
params [["_village", createHashMap, [createHashMap]], ["_sun", [6, 18], [[]]], ["_players", [], [[]]]];

if (!isServer) exitWith { 0 };

private _settings = _village get "settings";
private _spawned = 0;

{
    private _resident = _x;
    if (!(_resident get "dead") && {isNull (_resident get "unit")}) then {
        private _asleep = [dayTime, _sun select 0, _sun select 1, _resident get "wakeAt", _resident get "bedAt"] call RW_fnc_caAsleep;
        private _at = if (_asleep) then { _resident get "home" } else { [_village, _resident, "dest"] call RW_fnc_caWork };

        // A civilian appearing in front of a player breaks the illusion. He is tried again on the next pass.
        if (_players findIf { (_x distance2D _at) < 75 } == -1) then {
            private _group = _village get "group";
            if (isNull _group) then {
                _group = createGroup [civilian, true];
                _group setBehaviour "CARELESS";
                _group setCombatMode "BLUE";
                _group setSpeedMode (["LIMITED", "NORMAL"] select ((_settings get "walkSpeed") == "normal"));
                _group allowFleeing 0;
                _village set ["group", _group];
            };

            private _unit = _group createUnit [_resident get "class", _at, [], 0, "CAN_COLLIDE"];
            if (!isNull _unit) then {
                _unit setPosATL _at;
                _resident set ["unit", _unit];
                [_village get "id", [_unit]] call RW_fnc_tagFrom;

                // They are bystanders: nobody shoots them for being there, and they do not fight or look for fights.
                // They walk until RW_fnc_caWalk lets them run. forceWalk is local, and these units stay on the server.
                _unit setCaptive true;
                { _unit disableAI _x } forEach ["TARGET", "AUTOTARGET", "AUTOCOMBAT"];
                _unit setSkill ["courage", 1];
                _unit forceWalk true;
                _unit setVariable ["RW_ca_walking", true];

                _unit setVariable ["RW_ca", _resident];
                _unit setVariable ["RW_ca_village", _village];
                // Public so the ACE action on every client can tell a village civilian from any other.
                _unit setVariable ["RW_civilianActivity", _village get "id", true];

                _unit addEventHandler ["Killed", { _this call RW_fnc_caKilled }];
                _unit addEventHandler ["FiredNear", {
                    params ["_unit", "_firer", "_distance"];
                    private _resident = _unit getVariable "RW_ca";
                    private _village = _unit getVariable "RW_ca_village";
                    if (isNil "_resident" || {isNil "_village"}) exitWith {};
                    // FiredNear only reaches about 70 m, so this is the close gunfire. The 300 m fight is RW_fnc_caWalk.
                    // Every resident near the gun gets this for every round, so the village acts on it once a second.
                    if (time - (_village getOrDefault ["combatAt", -1e9]) >= 1) then {
                        _village set ["combatAt", time];
                        [_village] call RW_fnc_caWalk;
                    };
                    private _panic = (_village get "settings") get "panicTime";
                    if (_panic > 0 && {_distance < 100}) then { _resident set ["panicUntil", time + _panic] };
                }];

                if (_settings get "dynamicSimulation") then { _group enableDynamicSimulation true };

                if (_asleep) then {
                    [_village, _resident, "apply"] call RW_fnc_caSleep;
                } else {
                    // He arrives already at work, so nobody is seen walking in from nowhere.
                    if ((_resident get "job") == "wanderer") then {
                        _resident set ["until", time + random 30];
                        _resident set ["state", "dwell"];
                    } else {
                        _resident set ["dest", _at];
                        [_village, _resident, "anim"] call RW_fnc_caWork;
                        private _stay = if ((_resident get "job") == "fisherman") then { 1e9 } else { (_settings get "workMoveInterval") * (0.5 + random 1) };
                        _resident set ["until", time + _stay];
                        _resident set ["state", "work"];
                    };
                };

                if (_settings get "talkEnabled") then { [_unit, "RW_fnc_caAction"] call RW_fnc_unitJip };
                _spawned = _spawned + 1;
            };
        };
    };
} forEach (_village get "residents");

_spawned
