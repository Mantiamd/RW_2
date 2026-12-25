/*
    Builds one Mounted QRF zone's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Returns nil, after a warning, when the zone has no valid
    vehicle classnames.

    The call is a vehicle-side unit knowing about the trigger side, not that side entering the radius, so there
    is no spawn mode for the scheduler. triggered is import-only: a zone that already fired stays disarmed.
*/
params ["_source", ["_id", "", [""]]];

private _sides = ["east", "west", "independent", "civilian"];
private _label = format ["Mounted QRF '%1'", _id];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["targetSide", "TargetSide", "east", _sides],
    ["debug", "Debug", false],
    ["vehicleClassnames", "VehicleClassnames", [
        "vn_o_wheeled_z157_mg_02", "vn_o_wheeled_z157_mg_01", "vn_o_wheeled_btr40_mg_04"
    ]],
    ["minVehicles", "MinVehicles", 1],
    ["maxVehicles", "MaxVehicles", 2],
    ["crewClassname", "CrewClassname", [
        "O_hssn_pavn65_squadleader_type56", "O_hssn_pavn65_antitank_rpg2_sks", "O_hssn_pavn65_asstgunner_b40_type56",
        "O_hssn_pavn65_squadleader_k50m", "O_hssn_pavn65_machinegunner_dp27", "O_hssn_pavn65_asstgunner_dp27_sks",
        "O_hssn_pavn65_squadleader_sks", "O_hssn_pavn65_grenadier_sks", "O_hssn_pavn65_rifleman_sks",
        "O_hssn_pavn65_squadleader_type56", "O_hssn_pavn65_ammobearer", "O_hssn_pavn65_rifleman_type56"
    ]],
    ["fillCargo", "FillCargo", true],
    ["passengerClassnames", "PassengerClassnames", []],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 500],
    ["triggerHeight", "TriggerHeight", 20],
    ["chance", "Chance", 100],
    ["detectionThreshold", "DetectionThreshold", 1.5],
    ["spawnDistance", "SpawnDistance", 1000],
    ["safetyDistance", "SafetyDistance", 300],
    ["dismountDistance", "DismountDistance", 200],
    ["routeTypes", "RouteTypes", ["mainroad", "road", "track", "hidden"]],
    ["snapRadius", "SnapRadius", 200],
    ["responseCap", "ResponseCap", 3],
    ["groupCooldown", "GroupCooldown", 120]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);

// Contact tracking counts players of the trigger side. The call itself still watches every unit of that side.
_settings set ["detectAi", false];

private _minVehicles = (round (_settings get "minVehicles")) max 1;
_settings set ["minVehicles", _minVehicles];
_settings set ["maxVehicles", (round (_settings get "maxVehicles")) max _minVehicles];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["triggerHeight", (_settings get "triggerHeight") max 2];
_settings set ["chance", ((_settings get "chance") max 0) min 100];
_settings set ["detectionThreshold", ((_settings get "detectionThreshold") max 0) min 4];
_settings set ["spawnDistance", (_settings get "spawnDistance") max 10];
_settings set ["safetyDistance", (_settings get "safetyDistance") max 0];
_settings set ["dismountDistance", (_settings get "dismountDistance") max 0];
_settings set ["snapRadius", (_settings get "snapRadius") max 10];
_settings set ["responseCap", (round (_settings get "responseCap")) max 1];
_settings set ["groupCooldown", (_settings get "groupCooldown") max 0];

// Not an Eden attribute. A bad value leaves the zone armed rather than disarming it by mistake.
private _triggered = false;
if (_source isEqualType createHashMap && {"triggered" in _source}) then {
    private _value = _source get "triggered";
    if (_value isEqualType false) then {
        _triggered = _value;
    } else {
        [format ["%1 setting 'triggered' has the wrong type, so it stays armed.", _label]] call RW_fnc_warn;
    };
};
_settings set ["triggered", _triggered];

private _types = [_settings get "routeTypes", _label] call RW_fnc_rnParseTypes;
if (_types isEqualTo []) then {
    [format ["%1 has no valid road types, so it uses mainroad, road, track and hidden.", _label]] call RW_fnc_warn;
    _types = ["MAIN ROAD", "ROAD", "TRACK", "HIDE"];
};
_settings set ["routeTypes", _types];

private _vehicles = (_settings get "vehicleClassnames") select {
    private _ok = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "LandVehicle"};
    if (!_ok) then {
        [format ["%1 vehicle class '%2' is not a land vehicle class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _ok
};
if (_vehicles isEqualTo []) exitWith {
    [format ["%1 has no valid vehicle classnames, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};
_settings set ["vehicleClassnames", _vehicles];

private _fnc_isMan = { isClass (configFile >> "CfgVehicles" >> _this) && {_this isKindOf "CAManBase"} };

private _passengersGiven = (_settings get "passengerClassnames") isNotEqualTo [];
_settings set ["passengerClassnames", (_settings get "passengerClassnames") select {
    private _ok = _x call _fnc_isMan;
    if (!_ok) then {
        [format ["%1 passenger class '%2' is not an infantry class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _ok
}];

// An empty crew list uses the first passenger class so the column is the mission's men rather than the
// vehicle's default faction. With no passengers, spawn falls back to createVehicleCrew.
private _crew = (_settings get "crewClassname") select {
    private _ok = _x call _fnc_isMan;
    if (!_ok) then {
        [format ["%1 crew class '%2' is not an infantry class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _ok
};
if (_crew isEqualTo [] && {(_settings get "passengerClassnames") isNotEqualTo []}) then {
    _crew = [(_settings get "passengerClassnames") select 0];
};
_settings set ["crewClassname", _crew];

// An empty list is a choice (the default), so only a list with nothing usable in it is worth telling everyone about.
if (_passengersGiven && {_settings get "fillCargo"} && {(_settings get "passengerClassnames") isEqualTo []}) then {
    [format ["%1 has no valid passenger classnames, so the column spawns with crew only.", _label]] call RW_fnc_warn;
};

_settings
