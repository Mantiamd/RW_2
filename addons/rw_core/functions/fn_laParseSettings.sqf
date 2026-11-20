/*
    Builds the Land Animals settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Returns nil, after warning, when no species has a valid class.
    A missing class turns that species off and leaves the others running.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Land Animals '%1'", _id];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    ["animalSpacing", "AnimalSpacing", 1000],
    ["animalRadius", "AnimalRadius", 800],
    ["fieldChance", "FieldChance", 40],
    ["jungleChance", "JungleChance", 25],
    ["chickenShare", "ChickenShare", 50],
    ["henMin", "HenMin", 4],
    ["henMax", "HenMax", 6],
    ["goatMin", "GoatMin", 2],
    ["goatMax", "GoatMax", 4],
    ["dogMin", "DogMin", 3],
    ["dogMax", "DogMax", 5],
    ["henClassname", "HenClassname", "Hen_random_F"],
    ["cockClassname", "CockClassname", "Cock_random_F"],
    ["goatClassname", "GoatClassname", "Goat_random_F"],
    ["dogClassname", "DogClassname", "Fin_random_F"]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

// Below 100 m the map would roll a square every few dozen meters.
_settings set ["animalSpacing", (_settings get "animalSpacing") max 100];
_settings set ["animalRadius", (_settings get "animalRadius") max 0];
// Farther than the arrive distance, so a player walking the boundary does not flicker the animals.
_settings set ["animalLeave", (_settings get "animalRadius") + 200];
_settings set ["fieldChance", ((_settings get "fieldChance") max 0) min 100];
_settings set ["jungleChance", ((_settings get "jungleChance") max 0) min 100];
_settings set ["chickenShare", ((_settings get "chickenShare") max 0) min 100];

{
    _x params ["_minKey", "_maxKey"];
    _settings set [_minKey, round ((_settings get _minKey) max 0)];
    _settings set [_maxKey, round ((_settings get _maxKey) max (_settings get _minKey))];
} forEach [
    ["henMin", "henMax"],
    ["goatMin", "goatMax"],
    ["dogMin", "dogMax"]
];

// The same words the Field Index uses. A single point is tested with RW_fnc_fiMatch; the map is not scanned.
_settings set ["fieldKeywords", ["rice", "paddy", "crop", "wheat", "corn", "maize", "plantation"]];
// A herd spot may rise this far across 15 m. Steeper ground is left empty.
_settings set ["maxHeight", 3];

private _fnc_class = {
    params ["_key", "_name"];
    private _class = _settings get _key;
    if (isClass (configFile >> "CfgVehicles" >> _class)) exitWith { true };
    [format ["%1 %2 class '%3' is not a class, so that species is off.", _label, _name, _class]] call RW_fnc_warn;
    false
};

private _hen = ["henClassname", "hen"] call _fnc_class;
private _cock = ["cockClassname", "cock"] call _fnc_class;
private _chickens = _hen && {_cock};
private _goats = ["goatClassname", "goat"] call _fnc_class;
private _dogs = ["dogClassname", "dog"] call _fnc_class;
_settings set ["chickens", _chickens];
_settings set ["goats", _goats];
_settings set ["dogs", _dogs];

if (!_chickens && {!_goats} && {!_dogs}) exitWith {
    [format ["%1 has no valid animal classes, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

_settings
