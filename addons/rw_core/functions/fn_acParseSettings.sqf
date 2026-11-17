/*
    Builds one AI Crew module from an Eden module (object) or an import instruction (hashmap). Returns nil, after
    warning, when there is no infantry classname or no boat. Eden uses synced boats. The import names them
    with vehicles, and those names are not lowercased because Eden object names are case sensitive.
    This is for boats. A boat is not required to be touching the ground, because a floating boat never is.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["AI Crew '%1'", _id];

// [key, Eden variable, default, allowed values]. vehicles is resolved below.
private _spec = [
    ["debug", "Debug", false],
    ["crewSide", "CrewSide", "driver", ["driver", "east", "west", "independent", "civilian"]],
    ["gunnerClassnames", "GunnerClassnames", [
        "vn_b_men_usmc_recon_70_01", "vn_b_men_usmc_recon_70_02", "vn_b_men_usmc_recon_70_03", "vn_b_men_usmc_recon_70_09",
        "vn_b_men_usmc_recon_70_05", "vn_b_men_usmc_recon_70_04", "vn_b_men_usmc_recon_70_06", "vn_b_men_usmc_recon_70_07"
    ]],
    ["maxCrew", "MaxCrew", 0],
    ["aimingAccuracy", "AimingAccuracy", 0.8],
    ["aimingShake", "AimingShake", 0.6],
    ["aimingSpeed", "AimingSpeed", 0.9],
    ["spotDistance", "SpotDistance", 0.8],
    ["spotTime", "SpotTime", 0.8],
    ["courage", "Courage", 1],
    ["deletionDistance", "DeletionDistance", 30],
    ["monitorInterval", "MonitorInterval", 5],
    ["lockPositions", "LockPositions", true],
    ["requireEngineOff", "RequireEngineOff", true]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

{
    _settings set [_x, (0 max (_settings get _x)) min 1];
} forEach ["aimingAccuracy", "aimingShake", "aimingSpeed", "spotDistance", "spotTime", "courage"];
_settings set ["maxCrew", round ((_settings get "maxCrew") max 0)];
_settings set ["deletionDistance", (_settings get "deletionDistance") max 0];
_settings set ["monitorInterval", (_settings get "monitorInterval") max 1];

private _classes = [];
{
    if (isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"}) then {
        _classes pushBack _x;
    } else {
        [format ["%1 gunner classname '%2' is not an infantry class, so it was dropped.", _label, _x]] call RW_fnc_warn;
    };
} forEach (_settings get "gunnerClassnames");
_settings set ["gunnerClassnames", _classes];
if (_classes isEqualTo []) exitWith {
    [format ["%1 has no valid gunner classnames, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

private _fnc_vehicle = {
    params ["_object"];
    _object isEqualType objNull && {!isNull _object} && {_object isKindOf "Ship"}
};

private _vehicles = [];
private _vehiclesOk = true;
if (_source isEqualType objNull) then {
    {
        if ([_x] call _fnc_vehicle) then {
            if !(_x in _vehicles) then { _vehicles pushBack _x };
        } else {
            if !(_x isKindOf "Logic") then {
                [format ["%1 ignored a synced object because it is not a boat.", _label]] call RW_fnc_warn;
            };
        };
    } forEach (synchronizedObjects _source);
} else {
    private _raw = _source getOrDefault ["vehicles", []];
    private _names = [];
    if (_raw isEqualType "") then {
        private _separators = ", " + toString [9, 10, 13];
        _names = ((_raw splitString _separators) apply { _x trim [" ", 0] }) select { _x isNotEqualTo "" };
    } else {
        if (_raw isEqualType []) then {
            {
                if (_x isEqualType "") then {
                    private _name = _x trim [" ", 0];
                    if (_name isNotEqualTo "") then { _names pushBack _name };
                } else {
                    [format ["%1 ignored a vehicle entry because it is not an object name.", _label]] call RW_fnc_warn;
                };
            } forEach _raw;
        } else {
            [format ["%1 vehicles must be object names, so it was skipped.", _label]] call RW_fnc_warn;
            _vehiclesOk = false;
        };
    };
    if (_vehiclesOk) then {
        {
            private _found = missionNamespace getVariable [_x, objNull];
            if ([_found] call _fnc_vehicle) then {
                if !(_found in _vehicles) then { _vehicles pushBack _found };
            } else {
                if (isNull _found) then {
                    [format ["%1 vehicle '%2' was not found, so it was ignored.", _label, _x]] call RW_fnc_warn;
                } else {
                    [format ["%1 vehicle '%2' is not a boat, so it was ignored.", _label, _x]] call RW_fnc_warn;
                };
            };
        } forEach _names;
    };
};

if (!_vehiclesOk) exitWith { nil };
if (_vehicles isEqualTo []) exitWith {
    [format ["%1 has no boats, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

_settings set ["vehicles", _vehicles];
_settings
