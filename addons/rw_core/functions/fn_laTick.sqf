/*
    Rolls map squares around living players and shows each flock while a player is near it. One handler for the
    whole map, every few seconds. Server only.

    A square is rolled at most once, including a roll that places nothing. At most two new squares are rolled
    each pass so the first visit does not scan the map. The leave distance is larger than the arrive distance,
    and a flock that has walked toward a player is kept while he is still near one of the animals. An animal that was
    killed does not come back with the rest.
*/
if (!isServer) exitWith {};
if (isNil "RW_la_squares" || {isNil "RW_la_settings"}) exitWith {};

private _settings = RW_la_settings;
private _spacing = _settings get "animalSpacing";
private _radius = _settings get "animalRadius";
private _leave = _settings get "animalLeave";
private _keywords = _settings get "fieldKeywords";
private _debug = _settings get "debug";

private _positions = ((allPlayers - entities "HeadlessClient_F") select { alive _x }) apply { getPosATL _x };

private _fnc_near = {
    params ["_pos", "_range"];
    _positions findIf { _x distance2D _pos <= _range } != -1
};

private _fnc_make = {
    params ["_class", "_pos", "_dir"];
    private _animal = objNull;
    // A unit class gets a civilian group so it can use animal behaviour. A prop class is placed as an object.
    private _sim = toLower getText (configFile >> "CfgVehicles" >> _class >> "simulation");
    if (_class isKindOf "CAManBase" || {_class isKindOf "Animal_Base_F" || {_sim in ["soldier", "animal"]}}) then {
        private _group = createGroup [civilian, true];
        _animal = _group createUnit [_class, _pos, [], 0, "NONE"];
        if (isNull _animal) then { deleteGroup _group };
    };
    if (isNull _animal) then { _animal = createAgent [_class, _pos, [], 0, "NONE"] };
    if (isNull _animal) then { _animal = createVehicle [_class, _pos, [], 0, "NONE"] };
    if (isNull _animal) exitWith { objNull };
    _animal setDir _dir;
    _animal setPosATL [_pos select 0, _pos select 1, 0];
    // Captive so a passing patrol does not treat a flock as a fight.
    if (!isNull group _animal) then {
        _animal setCaptive true;
        _animal setBehaviour "CARELESS";
    };
    _animal
};

private _fnc_remove = {
    {
        if (!isNull _x) then {
            private _group = group _x;
            deleteVehicle _x;
            if (!isNull _group && {units _group isEqualTo []}) then { deleteGroup _group };
        };
    } forEach _this;
};

private _fnc_facts = {
    params ["_pos"];
    private _depth = -(getTerrainHeightASL _pos);
    private _raw = surfaceType _pos;
    private _name = toLower _raw;
    if (count _name > 0 && {_name select [0, 1] isEqualTo "#"}) then { _name = _name select [1] };
    private _trees = nearestTerrainObjects [_pos, ["TREE"], 15, false, true];
    private _cx = _pos select 0;
    private _cy = _pos select 1;
    private _heights = [
        _pos,
        [_cx + 15, _cy, 0],
        [_cx - 15, _cy, 0],
        [_cx, _cy + 15, 0],
        [_cx, _cy - 15, 0]
    ] apply { getTerrainHeightASL _x };
    createHashMapFromArray [
        ["pos", _pos],
        ["farmland", [_name, RW_la_clutter getOrDefault [_name, []], _keywords, []] call RW_fnc_fiMatch],
        ["deepWater", surfaceIsWater _pos && {_depth >= 0.3}],
        ["onRoad", isOnRoad _pos],
        ["nearBuilding", (nearestTerrainObjects [_pos, ["HOUSE", "BUILDING"], 8, false, true]) isNotEqualTo []],
        ["treeOnPoint", _trees findIf { _x distance2D _pos <= 2 } != -1],
        ["treeCount", count _trees],
        ["heightDiff", (selectMax _heights) - (selectMin _heights)]
    ]
};

private _fnc_line = {
    params ["_origin", "_count"];
    private _dir = random 360;
    private _spots = [];
    for "_i" from 0 to (_count - 1) do {
        private _shift = (_i - ((_count - 1) / 2)) * 5;
        private _along = [
            (_origin select 0) + (sin _dir) * _shift,
            (_origin select 1) + (cos _dir) * _shift,
            0
        ];
        private _depth = -(getTerrainHeightASL _along);
        if (surfaceIsWater _along && {_depth >= 0.3}) then { _along = _origin };
        _spots pushBack _along;
    };
    _spots
};

private _fnc_between = {
    params ["_min", "_max"];
    _min + floor random (((_max - _min) max 0) + 1)
};

private _fnc_draw = {
    if (!_debug) exitWith {};
    private _markers = [];
    {
        private _kind = _x get "kind";
        private _color = "ColorRed";
        private _text = "Dogs";
        if (_kind == "chickens") then {
            _color = "ColorCIV";
            _text = "Chickens";
        };
        if (_kind == "goats") then {
            _color = "ColorGreen";
            _text = "Goats";
        };
        _markers pushBack ["icon", _x get "pos", "mil_dot", _color, _text];
    } forEach RW_la_sites;
    [RW_la_id, _markers] call RW_fnc_dbDraw;
};

private _fnc_roll = {
    params ["_key", "_sx", "_sy"];
    private _x0 = _sx * _spacing;
    private _y0 = _sy * _spacing;
    private _x1 = (_x0 + _spacing) min worldSize;
    private _y1 = (_y0 + _spacing) min worldSize;
    private _width = (_x1 - _x0) max 1;
    private _height = (_y1 - _y0) max 1;
    private _samples = [];
    for "_i" from 1 to 10 do {
        _samples pushBack ([[_x0 + random _width, _y0 + random _height, 0]] call _fnc_facts);
    };
    // No animals inside a Home Base's exclusion area. 30 m more, because a group stands in a line 5 m apart.
    _samples = _samples select { [_x get "pos", 30] call RW_fnc_hbOutside };
    private _picked = [_samples, [random 100, random 100], _settings] call RW_fnc_laPick;
    RW_la_squares set [_key, true];
    if (_picked isEqualTo []) exitWith {
        if (_debug) then {
            diag_log format ["RW Land Animals '%1': square %2 rolled nothing.", RW_la_id, _key];
        };
    };

    _picked params ["_kind", "_spot"];
    private _members = [];
    switch (_kind) do {
        case "chickens": {
            private _hens = [_settings get "henMin", _settings get "henMax"] call _fnc_between;
            private _spots = [_spot, _hens + 1] call _fnc_line;
            {
                _members pushBack [_settings get "henClassname", _x];
            } forEach (_spots select [0, _hens]);
            _members pushBack [_settings get "cockClassname", _spots select _hens];
        };
        case "goats": {
            private _count = [_settings get "goatMin", _settings get "goatMax"] call _fnc_between;
            {
                _members pushBack [_settings get "goatClassname", _x];
            } forEach ([_spot, _count] call _fnc_line);
        };
        case "dogs": {
            private _count = [_settings get "dogMin", _settings get "dogMax"] call _fnc_between;
            {
                _members pushBack [_settings get "dogClassname", _x];
            } forEach ([_spot, _count] call _fnc_line);
        };
    };

    RW_la_sites pushBack (createHashMapFromArray [
        ["key", _key],
        ["pos", _spot],
        ["kind", _kind],
        ["members", _members],
        ["units", []],
        ["spawned", false]
    ]);
    [] call _fnc_draw;
    if (_debug) then {
        diag_log format ["RW Land Animals '%1': %2 planned at grid %3 (%4).",
            RW_la_id, _kind, [_spot] call RW_fnc_posToGrid, count _members];
    };
};

// The two rings around each player. Nearest unclaimed square first, and only two of them this pass.
if (_positions isNotEqualTo []) then {
    private _best = createHashMap;
    {
        private _player = _x;
        private _ix = floor ((_player select 0) / _spacing);
        private _iy = floor ((_player select 1) / _spacing);
        for "_dx" from -2 to 2 do {
            for "_dy" from -2 to 2 do {
                private _sx = _ix + _dx;
                private _sy = _iy + _dy;
                if (_sx >= 0 && {_sy >= 0} && {_sx * _spacing < worldSize} && {_sy * _spacing < worldSize}) then {
                    private _key = format ["%1:%2:%3", _spacing, _sx, _sy];
                    if !(_key in RW_la_squares) then {
                        private _centre = [(_sx + 0.5) * _spacing, (_sy + 0.5) * _spacing, 0];
                        private _dist = _player distance2D _centre;
                        private _known = _best get _key;
                        if (isNil "_known" || {_dist < (_known select 0)}) then {
                            _best set [_key, [_dist, _sx, _sy]];
                        };
                    };
                };
            };
        };
    } forEach _positions;

    private _queue = [];
    {
        private _row = _best get _x;
        _queue pushBack [_row select 0, _x, _row select 1, _row select 2];
    } forEach (keys _best);
    _queue sort true;

    private _budget = 2 min (count _queue);
    for "_n" from 0 to (_budget - 1) do {
        private _row = _queue select _n;
        [_row select 1, _row select 2, _row select 3] call _fnc_roll;
    };
};

{
    private _site = _x;
    private _units = (_site get "units") select { !isNull _x };
    _site set ["units", _units];
    private _spot = _site get "pos";

    if (_site get "spawned") then {
        private _keep = [_spot, _leave] call _fnc_near;
        if (!_keep) then {
            _keep = _units findIf { [getPosATL _x, _leave] call _fnc_near } != -1;
        };
        if (!_keep) then {
            _site set ["members", (_units select { alive _x }) apply { _x getVariable "RW_la_member" }];
            _units call _fnc_remove;
            _site set ["units", []];
            _site set ["spawned", false];
            if (_debug) then {
                diag_log format ["RW Land Animals '%1': %2 removed.", RW_la_id, _site get "kind"];
            };
        };
    } else {
        if ([_spot, _radius] call _fnc_near) then {
            private _created = [];
            {
                _x params ["_class", "_at"];
                private _animal = [_class, _at, random 360] call _fnc_make;
                if (!isNull _animal) then {
                    _animal setVariable ["RW_la_member", _x];
                    _created pushBack _animal;
                };
            } forEach (_site get "members");
            _site set ["units", _created];
            // Stay spawned even when nothing could be created, so a bad class does not retry every tick.
            _site set ["spawned", true];
            if (_created isEqualTo [] && {(_site get "members") isNotEqualTo []}) then {
                [format ["Land Animals '%1' could not create its %2 at grid %3.", RW_la_id, _site get "kind", [_spot] call RW_fnc_posToGrid]] call RW_fnc_warn;
            };
            if (_debug) then {
                diag_log format ["RW Land Animals '%1': %2 shown (%3).", RW_la_id, _site get "kind", count _created];
            };
        };
    };
} forEach RW_la_sites;
