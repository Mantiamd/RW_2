/*
    The shared Near Ambush watcher, every second for every armed or waiting site. Server only.

    Armed: the first on-foot trigger-side player inside the trigger radius lays out a line (RW_fnc_naLine) ahead of
    him and spawns it (RW_fnc_naSpawn). A site whose terrain holds no line stays armed and tries again 5 s later.
    Waiting: springs when a player walks into the kill zone, is wiped if every ambusher died first, and despawns and
    re-arms when no player has been near for the last part of a minute. Sprung and wiped sites are dropped.

    Direction of travel is each player's movement over the last few seconds, because velocity jumps with every
    sidestep. A player who has not moved 2 m in that time is taken to be heading where he faces.
*/
if (!isServer || {isNil "RW_na_sites"}) exitWith {};

private _sideKeys = ["east", "west", "independent", "civilian"];
private _sides = [east, west, independent, civilian];

{
    if (alive _x && {isNull objectParent _x}) then {
        private _now = getPosATL _x;
        private _sample = _x getVariable "RW_na_sample";
        if (isNil "_sample") then {
            _x setVariable ["RW_na_sample", [_now, time]];
        } else {
            _sample params ["_was", "_at"];
            if (time - _at >= 3) then {
                if (_was distance2D _now >= 2) then {
                    _x setVariable ["RW_na_heading", [_was getDir _now, time]];
                };
                _x setVariable ["RW_na_sample", [_now, time]];
            };
        };
    };
} forEach allPlayers;

private _fnc_travelDir = {
    params ["_player"];
    private _heading = _player getVariable ["RW_na_heading", [0, -1e9]];
    [getDir _player, _heading select 0] select (time - (_heading select 1) < 6)
};

{
    private _site = _x;
    private _settings = _site get "settings";
    private _id = _site get "id";
    private _pos = _site get "pos";
    private _debug = _settings get "debug";
    private _players = [_sides select (_sideKeys find (_settings get "triggerSide"))] call RW_fnc_naPlayers;

    switch (_site get "status") do {
        case "armed": {
            if (time < (_site getOrDefault ["retryAt", 0])) exitWith {};
            private _radius = _settings get "triggerRadius";
            private _index = _players findIf { _x distance2D _pos < _radius };
            if (_index == -1) exitWith {};

            private _player = _players select _index;
            private _travelDir = [_player] call _fnc_travelDir;
            private _size = (_settings get "minGroupSize") + floor random ((_settings get "maxGroupSize") - (_settings get "minGroupSize") + 1);
            private _line = [getPosATL _player, _travelDir, _size] call RW_fnc_naLine;
            if (_line isEqualTo []) exitWith {
                _site set ["retryAt", time + 5];
                if (_debug) then {
                    diag_log format ["RW Near Ambush '%1': %2 heading %3 triggered it, but no line fits the terrain ahead of him.",
                        _id, name _player, round _travelDir];
                };
            };
            [_site, _line, _travelDir] call RW_fnc_naSpawn;
            if (_debug) then {
                diag_log format ["RW Near Ambush '%1': triggered by %2 heading %3.", _id, name _player, round _travelDir];
            };
        };

        case "waiting": {
            private _group = _site get "group";
            if !(_group getVariable ["RW_na_placed", false]) exitWith {};
            if (_group getVariable ["RW_na_sprung", false]) exitWith {};

            private _alive = (units _group) select { alive _x };
            if (_alive isEqualTo []) exitWith {
                _site set ["status", "wiped"];
                [_site] call RW_fnc_naReport;
                if (_debug) then { diag_log format ["RW Near Ambush '%1': wiped before it sprang.", _id] };
            };

            (_site get "line") params ["_center", "", "", "_travelDir"];
            private _spring = if ((_site get "mode") == "front") then {
                _players findIf { _x distance2D _center < 25 } != -1
            } else {
                // Abreast of the line centre: past the perpendicular through it, measured along the travel direction.
                private _dirVec = [sin _travelDir, cos _travelDir, 0];
                _players findIf {
                    (_x distance2D _center < 60) && {(((getPosATL _x) vectorDiff _center) vectorDotProduct _dirVec) >= 0}
                } != -1
            };
            if (!_spring) then {
                _spring = _players findIf {
                    private _player = _x;
                    _alive findIf { _x distance2D _player < 15 } != -1
                } != -1;
            };
            if (_spring) exitWith { [_site, false] call RW_fnc_naSpring };

            if (time - (_site get "spawnTime") > 60
                && {_players findIf { _x distance2D _pos < (_settings get "triggerRadius") + 100 } == -1}) then {
                ["unsprung", [_group]] call RW_fnc_tagGone;
                { deleteVehicle _x } forEach units _group;
                deleteGroup _group;
                _site set ["group", grpNull];
                _site set ["line", []];
                _site set ["mode", ""];
                _site set ["status", "armed"];
                [_site] call RW_fnc_naReport;
                if (_debug) then { diag_log format ["RW Near Ambush '%1': players left before it sprang, so it despawned and re-armed.", _id] };
            };
        };
    };
} forEach RW_na_sites;

RW_na_sites = RW_na_sites select { (_x get "status") in ["armed", "waiting"] };
