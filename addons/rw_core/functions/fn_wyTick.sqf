/*
    The shared Waterway Ambush watcher, every second for every armed or waiting site. Server only.

    Armed: the first boat or wading player inside the trigger radius spawns the line planned at Create
    (RW_fnc_wySpawn). Waiting: springs when one of them is abreast of the line, is wiped if every ambusher died
    first, and despawns and re-arms once no player has been near for a full minute. The abreast check
    is a stretch of river rather than a point, because a boat covers more ground between ticks than a walking man.
    Players on the bank do not trip that check; coming within 15 m of an ambusher does. Sprung and wiped sites are
    dropped. The planned line is kept, so a re-armed site uses the same bank.
*/
if (!isServer || {isNil "RW_wy_sites"}) exitWith {};

private _sideKeys = ["east", "west", "independent", "civilian"];
private _sides = [east, west, independent, civilian];

private _fnc_travelDir = {
    params ["_player"];
    private _vel = velocity _player;
    private _speed = vectorMagnitude [_vel select 0, _vel select 1, 0];
    // A boat's velocity is its direction of travel. It does not sidestep, so the position sampling Near Ambush
    // uses for men on foot is not needed. A boat that has nearly stopped is taken to be heading where it faces.
    if (_speed >= 1) then { ((_vel select 0) atan2 (_vel select 1) + 360) mod 360 } else { getDir _player }
};

{
    private _site = _x;
    private _settings = _site get "settings";
    private _id = _site get "id";
    private _pos = _site get "pos";
    private _debug = _settings get "debug";
    private _triggerSide = _sides select (_sideKeys find (_settings get "triggerSide"));
    private _waterPlayers = [_triggerSide, "water"] call RW_fnc_wyPlayers;

    switch (_site get "status") do {
        case "armed": {
            private _radius = _settings get "triggerRadius";
            private _index = _waterPlayers findIf { _x distance2D _pos < _radius };
            if (_index == -1) exitWith {};

            private _player = _waterPlayers select _index;
            [_site, [_player] call _fnc_travelDir] call RW_fnc_wySpawn;
            if (_debug) then {
                diag_log format ["RW Waterway Ambush '%1': triggered by %2.", _id, name _player];
            };
        };

        case "waiting": {
            private _group = _site get "group";
            if !(_group getVariable ["RW_wy_placed", false]) exitWith {};
            if (_group getVariable ["RW_wy_sprung", false]) exitWith {};

            private _alive = (units _group) select { alive _x };
            if (_alive isEqualTo []) exitWith {
                _site set ["status", "wiped"];
                [_site] call RW_fnc_wyReport;
                if (_debug) then { diag_log format ["RW Waterway Ambush '%1': wiped before it sprang.", _id] };
            };

            private _center = (_site get "line") select 0;
            private _axis = _site get "axisDir";
            private _axisVec = [sin _axis, cos _axis, 0];
            private _spring = _waterPlayers findIf {
                private _at = getPosATL _x;
                private _offset = _at vectorDiff _center;
                abs (_offset vectorDotProduct _axisVec) <= 30 && { _at distance2D _center <= 70 }
            } != -1;
            if (!_spring) then {
                private _ground = [_triggerSide, "ground"] call RW_fnc_wyPlayers;
                _spring = _ground findIf {
                    private _player = _x;
                    _alive findIf { _x distance2D _player < 15 } != -1
                } != -1;
            };
            if (_spring) exitWith { [_site, false] call RW_fnc_wySpring };

            if (([_triggerSide, "ground"] call RW_fnc_wyPlayers) findIf { _x distance2D _pos < (_settings get "triggerRadius") + 100 } != -1) then { _site set ["lastNear", time] };
            if (time - ((_site getOrDefault ["lastNear", 0]) max (_site get "spawnTime")) > 60) then {
                ["unsprung", [], [_group]] call RW_fnc_removeSpawned;
                _site set ["group", grpNull];
                _site set ["status", "armed"];
                [_site] call RW_fnc_wyReport;
                if (_debug) then { diag_log format ["RW Waterway Ambush '%1': players left before it sprang, so it despawned and re-armed.", _id] };
            };
        };
    };
} forEach RW_wy_sites;

RW_wy_sites = RW_wy_sites select { (_x get "status") in ["armed", "waiting"] };
