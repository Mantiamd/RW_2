/*
    Builds one POW objective's settings from an Eden module (object) or an import instruction (hashmap), including
    the shared defender settings, the prisoners, the parsed composition and the decoy sites.
    Missing or invalid values use the defaults below. Returns nil, after warning, when no prisoner is valid.
    Extraction is a Home Base.

    "prisoners" is a list of persons (RW_fnc_objectivePerson), each with a "state". The import gives each prisoner
    as a classname or a list of [key, value] pairs (class, name, face, speaker, loadout, and state to carry over
    "extracted" or "dead"); Eden gives the same list as text. A rescued or failed objective carries its outcome to
    every prisoner, and an objective whose prisoners were all extracted or killed before is rescued or failed.

    "decoys" is a list of [pos, direction, composition entries]. Eden decoys get the module's direction from
    RW_fnc_modulePOW, because the module rotation isn't known here.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["POW '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];
private _fromImport = _source isEqualType createHashMap;

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    // Import only: the previous cycle's outcome, in the same values the export writes.
    ["status", "Status", "pending", ["pending", "spawned", "engaged", "rescued", "failed"]],
    ["prisonerSide", "PrisonerSide", "civilian", _sides],
    // Import only: in Eden the module's own rotation is used.
    ["direction", "Direction", 0],
    ["clearRadius", "ClearRadius", 15],
    ["disableSimulation", "DisableSimulation", true],
    ["spawnMode", "SpawnMode", "trigger", ["trigger", "timer"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 800],
    ["triggerHeight", "TriggerHeight", 20],
    // A flying aircraft of the trigger side this close also spawns it (RW_fnc_airNear). 0 or less is ground only.
    ["airRadius", "AirTriggerRadius", 4000],
    ["spawnDelay", "SpawnDelay", 0],
    ["rovingSentry", "RovingSentry", true]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label] call RW_fnc_objectiveGarrisonSettings);
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);
_settings merge ([_source, _label] call RW_fnc_bcSiteSettings);
_settings merge ([_source, _label] call RW_fnc_btSiteSettings);
_settings merge ([_source, _label, [
    "A foul smell of latrines and unwashed bodies drifts on the breeze...",
    "You catch the stench of infected wounds...",
    "The air carries the smell of men kept too long in cages...",
    "Something smells of rust and sweat and fear nearby..."
]] call RW_fnc_objectiveSmellSettings);

_settings set ["clearRadius", (_settings get "clearRadius") max 0];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];

// An objective exists once, so the spawn scheduler's repeat settings are fixed rather than offered.
_settings set ["repeat", false];
_settings set ["repeatInterval", 0];
_settings set ["maxActive", 1];

private _raw = if (_fromImport) then { _source getOrDefault ["prisoners", []] } else {
    private _text = (_source getVariable ["Prisoners", ""]) trim [" " + toString [9, 10, 13], 0];
    if (_text isEqualTo "") then { [] } else { parseSimpleArray _text }
};
if !(_raw isEqualType []) then { _raw = [] };

private _status = _settings get "status";
private _prisoners = [];
{
    private _prisonerLabel = format ["%1 prisoner %2", _label, _forEachIndex + 1];
    private _data = if (_x isEqualType []) then { [_x] call RW_fnc_pairsToHashMap } else { _x };
    if (isNil "_data") then {
        [format ["%1 is not a classname or a list of [key, value] pairs, so it is skipped.", _prisonerLabel]] call RW_fnc_warn;
    } else {
        private _prisoner = [_data, _prisonerLabel] call RW_fnc_objectivePerson;
        if (!isNil "_prisoner") then {
            private _state = if (_data isEqualType createHashMap) then { _data getOrDefault ["state", ""] } else { "" };
            // Only finished prisoners carry over; one that was held last cycle is held again.
            if !(_state in ["extracted", "dead"]) then { _state = "restrained" };
            if (_status == "rescued" && {_state == "restrained"}) then { _state = "extracted" };
            if (_status == "failed" && {_state == "restrained"}) then { _state = "dead" };
            _prisoner set ["state", _state];
            _prisoners pushBack _prisoner;
        };
    };
} forEach _raw;

if (_prisoners isEqualTo []) exitWith {
    [format ["%1 has no valid prisoners, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};
_settings set ["prisoners", _prisoners];

// A rescue that already happened stays rescued; a site that was only spawned or engaged starts again, unless
// every prisoner was already brought out or killed.
if !(_status in ["rescued", "failed"]) then {
    _status = "pending";
    if ((_prisoners findIf { (_x get "state") == "restrained" }) == -1) then {
        _status = ["failed", "rescued"] select ((_prisoners findIf { (_x get "state") == "extracted" }) != -1);
    };
};
_settings set ["status", _status];

private _composition = if (_fromImport) then {
    _source getOrDefault ["composition", []]
} else {
    _source getVariable ["Composition", ""]
};
_composition = [_composition, _label] call RW_fnc_parseComposition;
_settings set ["composition", _composition];

_settings set ["decoys", [_source, _composition, _settings get "direction", _label] call RW_fnc_objectiveDecoys];

_settings
