/*
    Chooses a flock for one map square from samples the caller already measured. Returns [kind, position] or [].
    kind is "chickens", "goats" or "dogs".

    A sample is a hashmap: pos, farmland, deepWater, onRoad, nearBuilding, treeOnPoint, treeCount, heightDiff.
    rolls is [chance, species], each from 0 up to 100. chance is compared with the farmland or jungle chance.
    species picks chickens when it is below chickenShare.

    Farmland wins when the square has both, so a dog pack never stands in a paddy. A rejected sample never counts.
*/
params [
    ["_samples", [], [[]]],
    ["_rolls", [0, 0], [[]]],
    ["_settings", createHashMap, [createHashMap]]
];

private _maxHeight = _settings getOrDefault ["maxHeight", 3];
private _field = [];
private _jungle = [];

{
    private _sample = _x;
    private _ok = !(_sample getOrDefault ["deepWater", false])
        && {!(_sample getOrDefault ["onRoad", false])}
        && {!(_sample getOrDefault ["nearBuilding", false])}
        && {!(_sample getOrDefault ["treeOnPoint", false])}
        && {(_sample getOrDefault ["heightDiff", 0]) <= _maxHeight};
    if (_ok) then {
        if (_sample getOrDefault ["farmland", false]) then {
            _field pushBack _sample;
        } else {
            if ((_sample getOrDefault ["treeCount", 0]) >= 2) then { _jungle pushBack _sample };
        };
    };
} forEach _samples;

_rolls params [["_chance", 0, [0]], ["_species", 0, [0]]];

private _result = [];
if (_field isNotEqualTo []) then {
    private _chickens = _settings getOrDefault ["chickens", true];
    private _goats = _settings getOrDefault ["goats", true];
    if ((_chickens || {_goats}) && {_chance < (_settings getOrDefault ["fieldChance", 40])}) then {
        // Below the share the flock is chickens, unless that species was turned off.
        private _kind = "goats";
        if (_chickens && {!_goats || {_species < (_settings getOrDefault ["chickenShare", 50])}}) then {
            _kind = "chickens";
        };
        _result = [_kind, (_field select 0) get "pos"];
    };
} else {
    if (_jungle isNotEqualTo [] && {_settings getOrDefault ["dogs", true]} && {_chance < (_settings getOrDefault ["jungleChance", 25])}) then {
        _result = ["dogs", (_jungle select 0) get "pos"];
    };
};

_result
