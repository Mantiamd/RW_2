/*
    Shows each waterway herd and flock while a player is near its site, and removes them once every player has
    moved away. One handler for every lane, every few seconds. Server only.

    The leave distance is larger than the arrive distance. A herd that has walked toward a player is kept while
    he is still near one of the animals, so it does not vanish in front of him. A buffalo that was killed does not come
    back with the rest.
*/
if (!isServer) exitWith {};
if (isNil "RW_waterway_sites" || {RW_waterway_sites isEqualTo []}) exitWith {};

private _positions = ((allPlayers - entities "HeadlessClient_F") select { alive _x }) apply { getPosATL _x };

private _fnc_near = {
    params ["_pos", "_radius"];
    _positions findIf { _x distance2D _pos <= _radius } != -1
};

private _fnc_make = {
    params ["_class", "_pos", "_dir", "_fly"];
    private _spot = [_pos select 0, _pos select 1, 0];
    private _animal = objNull;
    if (_fly) then {
        // Seagull is a CfgNonAIVehicles bird. createAgent cannot create it. The Animals module uses createVehicle
        // on the ground, then moves the bird with camSetPos.
        if (isClass (configFile >> "CfgNonAIVehicles" >> _class)) then {
            _animal = createVehicle [_class, _spot, [], 0, "NONE"];
        };
    } else {
        _animal = createAgent [_class, _spot, [], 0, "NONE"];
        if (isNull _animal) then {
            private _sim = toLower getText (configFile >> "CfgVehicles" >> _class >> "simulation");
            if (_class isKindOf "CAManBase" || {_class isKindOf "Animal_Base_F" || {_sim in ["soldier", "animal"]}}) then {
                private _group = createGroup [civilian, true];
                _animal = _group createUnit [_class, _spot, [], 0, "NONE"];
                if (isNull _animal) then { deleteGroup _group };
            };
            if (isNull _animal) then { _animal = createVehicle [_class, _spot, [], 0, "NONE"] };
        };
        if (!isNull _animal) then {
            _animal setPosATL [_pos select 0, _pos select 1, 0];
            // Captive so a passing patrol does not treat a herd as a fight.
            if (!isNull group _animal) then {
                _animal setCaptive true;
                _animal setBehaviour "CARELESS";
            };
        };
    };
    if (isNull _animal) exitWith { objNull };
    _animal setDir _dir;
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

{
    private _site = _x;
    private _units = (_site get "units") select { !isNull _x };
    _site set ["units", _units];
    private _water = _site get "water";

    if (_site get "spawned") then {
        private _keep = [_water, _site get "leave"] call _fnc_near;
        if (!_keep) then {
            _keep = _units findIf { [getPosATL _x, _site get "leave"] call _fnc_near } != -1;
        };
        if (!_keep) then {
            _site set ["buffalo", (_units select { alive _x && {!isNil { _x getVariable "RW_waterway_spot" }} }) apply { _x getVariable "RW_waterway_spot" }];
            _units call _fnc_remove;
            _site set ["units", []];
            _site set ["spawned", false];
            if (_site get "debug") then {
                diag_log format ["RW Waterway '%1': animals removed.", _site get "id"];
            };
        };
    } else {
        if ([_water, _site get "radius"] call _fnc_near) then {
            private _created = [];
            {
                private _animal = [_site get "buffaloClass", _x, _site get "facing", false] call _fnc_make;
                if (!isNull _animal) then {
                    _animal setVariable ["RW_waterway_spot", _x];
                    _created pushBack _animal;
                };
            } forEach (_site get "buffalo");
            private _flock = [];
            {
                private _bird = [_site get "seagullClass", _x, _site get "facing", true] call _fnc_make;
                if (!isNull _bird) then {
                    _created pushBack _bird;
                    _flock pushBack _bird;
                };
            } forEach (_site getOrDefault ["seagull", []]);
            _site set ["units", _created];
            // Stay spawned even when nothing could be created, so a bad class does not retry every tick.
            _site set ["spawned", true];
            // The bird has no pathfinding. The Animals module lifts it by aiming a camera position over the water.
            if (_flock isNotEqualTo []) then {
                [_site, _flock] spawn {
                    params ["_site", "_flock"];
                    private _height = getNumber (configFile >> "CfgNonAIVehicles" >> (_site get "seagullClass") >> "maxHeight");
                    if (_height < 5) then { _height = 30 };
                    private _water = _site get "water";
                    private _surface = (getTerrainHeightASL _water) max 0;
                    while { _site get "spawned" } do {
                        private _flying = _flock select { !isNull _x };
                        if (_flying isEqualTo []) exitWith {};
                        {
                            _x camSetPos [
                                (_water select 0) - _height + random (2 * _height),
                                (_water select 1) - _height + random (2 * _height),
                                _surface + (_height * (0.5 + random 0.5))
                            ];
                            _x camCommit 0;
                        } forEach _flying;
                        sleep 1;
                    };
                };
            };
            if (_created isEqualTo [] && {(_site get "buffalo") isNotEqualTo [] || {_site get "seagulls"}}) then {
                [format ["Waterway lane '%1' could not create its animals at grid %2.", _site get "id", [_water] call RW_fnc_posToGrid]] call RW_fnc_warn;
            };
            if (_site get "debug") then {
                diag_log format ["RW Waterway '%1': animals shown (%2).", _site get "id", count _created];
            };
        };
    };
} forEach RW_waterway_sites;
