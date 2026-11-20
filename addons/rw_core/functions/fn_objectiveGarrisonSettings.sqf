/*
    Reads the defender settings shared by every objective type from an Eden module (object) or an import
    instruction (hashmap), so each objective's parser merges the same settings. Returns a hashmap.
    No valid defender or patrol classnames means the objective spawns without defenders.
    _label names the owner in warnings, for example "Destroy 'D1'".
    _defenderClassnames is used when the source leaves the list out, so one objective can default to its own men.
    _patrolRadiusMax is the default maximum patrol radius, which must match the module's RW_OBJ_DEFENDERS_DEF value.
    Below the minimum radius it means every patrol walks the minimum radius.
    _outerPatrolCount is the default number of outer patrols, which walk a wider band than the patrols, and must match
    the module's RW_OBJ_DEFENDERS_OUTER value. 0 keeps the objective without them.
    _patrolClassnames is used when the source leaves the patrol list out. Empty still means the patrols use the
    defender classnames.
*/
params ["_source", ["_label", "", [""]], ["_defenderClassnames", [], [[]]], ["_patrolRadiusMax", 0, [0]], ["_outerPatrolCount", 0, [0]], ["_patrolClassnames", [], [[]]]];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["defenderSide", "DefenderSide", "east", ["east", "west", "independent", "civilian"]],
    ["defenderClassnames", "DefenderClassnames", _defenderClassnames],
    ["sentryChance", "SentryChance", 100],
    ["sentryMin", "SentryMin", 2],
    ["sentryMax", "SentryMax", 4],
    ["sentryRadius", "SentryRadius", 25],
    ["patrolChance", "PatrolChance", 100],
    ["patrolClassnames", "PatrolClassnames", _patrolClassnames],
    ["patrolCount", "PatrolCount", 1],
    ["patrolMinSize", "PatrolMinSize", 2],
    ["patrolMaxSize", "PatrolMaxSize", 4],
    ["patrolRadius", "PatrolRadius", 100],
    ["patrolRadiusMax", "PatrolRadiusMax", _patrolRadiusMax],
    ["outerPatrolChance", "OuterPatrolChance", 100],
    ["outerPatrolCount", "OuterPatrolCount", _outerPatrolCount],
    ["outerPatrolRadius", "OuterPatrolRadius", 200],
    ["outerPatrolRadiusMax", "OuterPatrolRadiusMax", 400],
    ["detectionThreshold", "DetectionThreshold", 1.5],
    ["detectAi", "DetectAI", false],
    ["dynamicSimulation", "DynamicSimulation", true],
    ["lambsReinforce", "LambsReinforce", true]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

_settings set ["sentryChance", ((_settings get "sentryChance") max 0) min 100];
private _sentryMin = (round (_settings get "sentryMin")) max 0;
_settings set ["sentryMin", _sentryMin];
_settings set ["sentryMax", (round (_settings get "sentryMax")) max _sentryMin];
_settings set ["sentryRadius", (_settings get "sentryRadius") max 5];
_settings set ["patrolChance", ((_settings get "patrolChance") max 0) min 100];
_settings set ["patrolCount", (round (_settings get "patrolCount")) max 0];
private _patrolMin = (round (_settings get "patrolMinSize")) max 1;
_settings set ["patrolMinSize", _patrolMin];
_settings set ["patrolMaxSize", (round (_settings get "patrolMaxSize")) max _patrolMin];
private _patrolRadius = (_settings get "patrolRadius") max 20;
_settings set ["patrolRadius", _patrolRadius];
_settings set ["patrolRadiusMax", (_settings get "patrolRadiusMax") max _patrolRadius];
_settings set ["outerPatrolChance", ((_settings get "outerPatrolChance") max 0) min 100];
_settings set ["outerPatrolCount", (round (_settings get "outerPatrolCount")) max 0];
private _outerRadius = (_settings get "outerPatrolRadius") max 20;
_settings set ["outerPatrolRadius", _outerRadius];
_settings set ["outerPatrolRadiusMax", (_settings get "outerPatrolRadiusMax") max _outerRadius];

{
    private _key = _x;
    _settings set [_key, (_settings get _key) select {
        private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
        if (!_valid) then {
            [format ["%1 %2 class '%3' is not an infantry class, so it is ignored.", _label, ["defender", "patrol"] select (_key == "patrolClassnames"), _x]] call RW_fnc_warn;
        };
        _valid
    }];
} forEach ["defenderClassnames", "patrolClassnames"];

_settings
