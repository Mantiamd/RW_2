/*
    Places the village's scenery once at Create: boats and cages along the shore, and carts and stalls inside
    each field. A field another village has already furnished is left out. They are not part of the pooled residents
    and are never deleted. Each one is placed on the water surface where it falls on water and on the ground
    elsewhere, and is frozen and made undamageable so a boat does not drift off or sink. A kind is skipped when its spawn setting is off or its class list is empty.
    Server only.

    fishingObjectCount is a total for the village. The shore list is already that many points, 4 m back from the
    water and 20 m apart, and one object is placed on each. Fishermen walk to those same points.
*/
params [["_village", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

private _settings = _village get "settings";
private _objects = [];

private _fnc_place = {
    params ["_class", "_at"];
    private _object = createVehicle [_class, _at, [], 0, "CAN_COLLIDE"];
    // Frozen before it is moved, so a boat cannot bob off the bank in the frame it is created.
    _object enableSimulationGlobal false;
    _object allowDamage false;
    _object setDir random 360;
    if (surfaceIsWater _at) then {
        _object setPosASL [_at select 0, _at select 1, 0];
    } else {
        _object setPosATL [_at select 0, _at select 1, 0];
        _object setVectorUp (surfaceNormal _at);
    };
    _objects pushBack _object;
};

private _fishing = _settings get "fishingObjectClassnames";
private _shore = _village get "shore";
if ((_settings get "spawnFishingObjects") && {_fishing isNotEqualTo []} && {(_settings get "fishingObjectCount") >= 1} && {_shore isNotEqualTo []}) then {
    { [selectRandom _fishing, _x] call _fnc_place } forEach _shore;
};

private _fieldObjects = _settings get "fieldObjectClassnames";
if ((_settings get "spawnFieldObjects") && {_fieldObjects isNotEqualTo []} && {(_settings get "fieldObjectCount") >= 1}) then {
    // Villages close together find the same farmland, and nothing here is ever deleted.
    private _taken = missionNamespace getVariable ["RW_ca_furnished", []];
    private _own = [];
    {
        private _field = _x;
        private _centre = _field get "pos";
        if (_taken findIf { _x distance2D _centre < 50 } != -1) then { continue };
        _own pushBack _centre;
        for "_i" from 1 to (_settings get "fieldObjectCount") do {
            // Anywhere in the rectangle, the same layout the field workers walk, but never inside a Home Base area:
            // up to 10 draws, and the object is left out when none lands outside.
            for "_try" from 1 to 10 do {
                private _point = [_field, (random 1) - 0.5, (random 1) - 0.5] call RW_fnc_caRectPoint;
                if ([_point] call RW_fnc_hbOutside) exitWith { [selectRandom _fieldObjects, _point] call _fnc_place };
            };
        };
    } forEach (_settings get "fields");
    RW_ca_furnished = _taken + _own;
};

_village set ["objects", _objects];
