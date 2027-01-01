/*
    Builds one Home Base from an Eden module (object) or an import instruction (hashmap). Missing or invalid values
    use the defaults below. "objects" holds the intel turn-in objects: everything synced to an Eden module, or the
    import's referenceObject. No object is valid. A named object that cannot be found warns, and the zone is kept.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Home Base '%1'", _id];

// [key, Eden variable, default]. referenceObject is import only; Eden syncs the object and has no attribute for it.
private _spec = [
    ["debug", "Debug", false],
    ["turnInRadius", "TurnInRadius", 50],
    ["exclusionRadius", "ExclusionRadius", 500],
    ["height", "Height", 50],
    ["disableRations", "DisableRations", true],
    ["referenceObject", "ReferenceObject", ""]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings set ["turnInRadius", (_settings get "turnInRadius") max 5];
_settings set ["exclusionRadius", (_settings get "exclusionRadius") max 0];
_settings set ["height", (_settings get "height") max 0];

private _objects = [];
if (_source isEqualType objNull) then {
    _objects = (synchronizedObjects _source) select { !(_x isKindOf "Logic") };
} else {
    private _name = (_settings get "referenceObject") trim [" ", 0];
    _settings set ["referenceObject", _name];
    if (_name isNotEqualTo "") then {
        private _found = missionNamespace getVariable [_name, objNull];
        if (_found isEqualType objNull && {!isNull _found}) then {
            _objects = [_found];
        } else {
            [format ["%1 referenceObject '%2' is not an object, so intel can be turned in only with the self-action inside the exclusion radius.", _label, _name]] call RW_fnc_warn;
        };
    };
};
_settings set ["objects", _objects];

_settings
