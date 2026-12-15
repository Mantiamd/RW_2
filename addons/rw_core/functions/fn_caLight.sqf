/*
    Night lights in homes where a resident is in or asleep.

    Called with a village on the server: it decides which homes are lit and sends that list to every machine.
    Called with [id, positions] where a player is: it builds or removes the local lightpoints. A light made on a
    dedicated server is invisible, so the lightpoints exist only on machines with an interface. The JIP id is the
    village, so a player who joins later gets the current list and a later call replaces it.
*/
params ["_first"];

if (_first isEqualType createHashMap) exitWith {
    if (isServer) then {
        private _village = _first;
        private _settings = _village get "settings";
        private _positions = [];

        // sunOrMoon is 0 at night and 1 in the day. Below a half is the same dark test the reference villages used.
        if ((_village get "active") && {sunOrMoon < 0.5}) then {
            private _buildings = [];
            {
                private _unit = _x get "unit";
                if (isNull _unit || {!alive _unit} || {_x get "dead"}) then { continue };
                private _home = _x get "home";
                if ((_x get "state") != "sleep" && {(_unit distance2D _home) >= 15}) then { continue };
                private _building = _x get "building";
                if (isNull _building || {_building in _buildings}) then { continue };
                _buildings pushBack _building;
                _positions pushBack (getPosATL _building);
            } forEach (_village get "residents");
        };

        // Strings, because sort does not order nested arrays. Rounded so a tiny position change does not rebuild the lights.
        private _key = _positions apply { format ["%1:%2", round (_x select 0), round (_x select 1)] };
        _key sort true;
        if (_key isNotEqualTo (_village getOrDefault ["lit", []])) then {
            _village set ["lit", _key];
            private _id = _village get "id";
            [_id, _positions] remoteExec ["RW_fnc_caLight", 0, "RW_ca_light_" + _id];
            if (_settings get "debug") then {
                diag_log format ["RW Civilian Activity '%1': %2 home light(s).", _id, count _positions];
            };
        };
    };
};

if (!hasInterface) exitWith {};

_this params ["_id", "_positions"];
if (isNil "RW_ca_lights") then { RW_ca_lights = createHashMap };
{ deleteVehicle _x } forEach (RW_ca_lights getOrDefault [_id, []]);

// The same warm swatches the reference used, scaled to the 0-1 range setLightColor takes.
private _colors = [
    [1, 0.851, 0.392],
    [1, 0.784, 0.314],
    [1, 0.706, 0.235],
    [0.902, 0.784, 0.471]
];

private _lights = [];
{
    private _pos = _x;
    private _houses = nearestTerrainObjects [_pos, ["HOUSE", "BUILDING"], 8, false, true];
    private _building = if (_houses isEqualTo []) then { objNull } else { _houses select 0 };
    private _light = "#lightpoint" createVehicleLocal [0, 0, 0];
    _light setPosATL [_pos select 0, _pos select 1, (_pos select 2) + 2.5];
    if (!isNull _building) then { _light lightAttachObject [_building, [0, 0, 2.5]] };
    private _color = selectRandom _colors;
    // A faint night light: enough to see from the street that someone lives there, not enough to light the yard.
    // 0.02 to 0.08 died within a few meters; 0.35 to 0.50 was far too bright; 0.10 to 0.15 was still a little bright.
    _light setLightBrightness (0.08 + random 0.04);
    _light setLightColor _color;
    // Half-strength ambient, so the glow stays around the house instead of washing over everything near it.
    _light setLightAmbient (_color vectorMultiply 0.5);
    _light setLightAttenuation [1, 0, 0, 0.05, 12, 30];
    _lights pushBack _light;
} forEach _positions;

RW_ca_lights set [_id, _lights];
