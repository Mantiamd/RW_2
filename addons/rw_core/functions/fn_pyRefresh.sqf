/*
    Rebuilds the result from the current settings and reports it. Returns the tier, so a plant can tell
    whether the sentence changed. pending, active and broken match dormant, rattled and broken.
*/
if (isNil "RW_py_settings") exitWith { "dormant" };

private _settings = RW_py_settings;
private _factor = [
    _settings get "planted",
    _settings get "minThreshold",
    _settings get "reductionPerItem",
    _settings get "floorPercent"
] call RW_fnc_pyFactor;
private _floor = (_settings get "floorPercent") / 100;
private _tier = [_factor, _floor] call RW_fnc_pyTier;

private _status = switch (_tier) do {
    case "rattled": { "active" };
    case "broken": { "broken" };
    default { "pending" };
};
private _message = switch (_tier) do {
    case "rattled": { _settings get "readingRattled" };
    case "broken": { _settings get "readingBroken" };
    default { _settings get "readingDormant" };
};

RW_py_result = createHashMapFromArray [
    ["status", _status],
    ["side", _settings get "side"],
    ["planted", _settings get "planted"],
    ["threshold", _settings get "minThreshold"],
    ["factor", _factor],
    ["floor", _floor],
    ["tier", _tier],
    ["message", _message]
];
[] call RW_fnc_pyReport;

_tier
