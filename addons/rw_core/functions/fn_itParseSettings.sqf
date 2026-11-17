/*
    Builds one Intel Turn-In's settings from an Eden module (object) or an import instruction (hashmap). Missing or
    invalid values use the defaults below. "objects" holds the objects synced to an Eden module; the import never
    has any. Returns nil, after warning, when nothing is synced and the object class is not an object class.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Intel Turn-In '%1'", _id];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    ["objectClass", "ObjectClass", "Land_CampingTable_F"],
    // Import only: in Eden the module's own rotation is used.
    ["direction", "Direction", 0]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

private _objects = if (_source isEqualType objNull) then {
    (synchronizedObjects _source) select { !(_x isKindOf "Logic") }
} else { [] };
_settings set ["objects", _objects];

private _class = _settings get "objectClass";
if (_objects isEqualTo [] && {!(isClass (configFile >> "CfgVehicles" >> _class))}) exitWith {
    [format ["%1 object class '%2' is not an object class, so it was skipped.", _label, _class]] call RW_fnc_warn;
    nil
};

_settings
