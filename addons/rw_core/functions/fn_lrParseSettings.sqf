/*
    Builds one Logistics Route's settings from an Eden module (object) or an import instruction (hashmap), including
    the stage list checked by RW_fnc_lrStages under "stages". Missing or invalid values use the defaults below.
    Returns nil, after warning, when the stage list is invalid or a stage type has no valid classnames.
*/
params ["_source", ["_id", "", [""]]];

private _fromImport = _source isEqualType createHashMap;
private _sides = ["east", "west", "independent", "civilian"];
private _label = format ["Logistics Route '%1'", _id];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["targetSide", "TargetSide", "east", _sides],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["debug", "Debug", false],
    ["loadInterval", "LoadInterval", 1200],
    ["presenceRadius", "PresenceRadius", 1000],
    // A flying aircraft of the trigger side this close also spawns it (RW_fnc_airNear). 0 or less is ground only.
    ["airRadius", "AirTriggerRadius", 4000],
    ["deleteSafeDistance", "DeleteSafeDistance", 500],
    ["boatClassnames", "BoatClassnames", ["vn_o_boat_01_00", "vn_o_boat_01_04", "vn_o_boat_02_01", "vn_o_boat_02_03"]],
    ["boatSpeed", "BoatSpeed", 15],
    ["truckClassnames", "TruckClassnames", ["vn_o_wheeled_z157_01", "vn_o_wheeled_z157_02"]],
    ["truckSpeed", "TruckSpeed", 25],
    ["crewClassname", "CrewClassname", ["O_hssn_nlf68_scout_mat49_localforce", "O_hssn_nlf68_scout_mat49_localforce"]],
    ["escortClassnames", "EscortClassnames", ["O_hssn_nlf68_scout_mat49_localforce", "O_hssn_nlf68_scout_mat49_localforce"]],
    ["cargoItems", "CargoItems", []],
    ["muleClassnames", "MuleClassnames", [
        "vn_c_men_22", "vn_c_men_24", "vn_c_men_26", "vn_c_men_28", "vn_c_men_31",
        "vn_c_men_15", "vn_c_men_17", "vn_c_men_01", "vn_c_men_02", "vn_c_men_03", "vn_c_men_04"
    ]],
    ["muleCount", "MuleCount", 3],
    ["muleSpeed", "MuleSpeed", 4],
    ["packClassnames", "PackClassnames", ["vn_o_pack_01", "vn_o_pack_02"]],
    // Each mule fills his pack with one of these, picked at random.
    ["packItems", "PackItems", ["vn_rpg2_mag", "vn_rpd_100_mag", "vn_rgd33_grenade_mag", "vn_type56_mag"]],
    ["revealDistance", "RevealDistance", 15],
    ["pistolChance", "PistolChance", 30],
    ["pistolClassname", "PistolClassname", "vn_m1911"],
    ["pistolMagazine", "PistolMagazine", "vn_m1911_mag"],
    ["guardClassname", "GuardClassname", ["O_hssn_nlf68_scout_mat49_localforce", "O_hssn_nlf68_scout_mat49_localforce"]],
    ["stashTime", "StashTime", 20],
    ["waitTime", "WaitTime", 120],
    ["crewLingerTime", "CrewLingerTime", 120],
    ["crewLeaveDistance", "CrewLeaveDistance", 300],
    ["dropRadius", "DropRadius", 100],
    ["refuseChance", "RefuseChance", 40],
    ["refuseChanceEscort", "RefuseChanceEscort", 70],
    ["directionChance", "DirectionChance", 50],
    ["waterSnapRadius", "WaterSnapRadius", 50],
    ["snapRadius", "SnapRadius", 200],
    ["detectionThreshold", "DetectionThreshold", 1.5],
    ["detectAi", "DetectAI", false]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);

{ _settings set [_x, (_settings get _x) max 60] } forEach ["loadInterval"];
{ _settings set [_x, (_settings get _x) max 100] } forEach ["presenceRadius"];
{ _settings set [_x, (_settings get _x) max 0] } forEach ["deleteSafeDistance", "stashTime", "waitTime", "crewLingerTime", "waterSnapRadius"];
{ _settings set [_x, (_settings get _x) max 1] } forEach ["boatSpeed", "truckSpeed", "muleSpeed", "revealDistance"];
{ _settings set [_x, (_settings get _x) max 10] } forEach ["crewLeaveDistance", "dropRadius", "snapRadius"];
{ _settings set [_x, ((_settings get _x) max 0) min 100] } forEach ["pistolChance", "refuseChance", "refuseChanceEscort", "directionChance"];
_settings set ["muleCount", (round (_settings get "muleCount")) max 1];

if ((_settings get "targetSide") isEqualTo (_settings get "triggerSide")) then {
    [format ["%1 has the same route side and trigger side, so the trigger side is west.", _label]] call RW_fnc_warn;
    _settings set ["triggerSide", ["west", "east"] select ((_settings get "targetSide") == "west")];
};

private _stagesData = if (_fromImport) then { _source getOrDefault ["stages", []] } else { _source getVariable ["Stages", ""] };
private _stages = [_stagesData, _label, _settings get "waitTime"] call RW_fnc_lrStages;
if (isNil "_stages") exitWith { nil };
_settings set ["stages", _stages];
private _types = _stages apply { _x get "type" };

private _fnc_classes = {
    params ["_key", "_kind", "_what"];
    _settings set [_key, (_settings get _key) select {
        private _ok = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf _kind};
        if (!_ok) then {
            [format ["%1 %2 class '%3' is not a %2 class, so it is ignored.", _label, _what, _x]] call RW_fnc_warn;
        };
        _ok
    }];
};
["boatClassnames", "Ship", "boat"] call _fnc_classes;
["truckClassnames", "LandVehicle", "truck"] call _fnc_classes;
["muleClassnames", "CAManBase", "mule"] call _fnc_classes;
["escortClassnames", "CAManBase", "escort"] call _fnc_classes;
["crewClassname", "CAManBase", "crew"] call _fnc_classes;
["guardClassname", "CAManBase", "stash man"] call _fnc_classes;

private _missing = "";
{
    _x params ["_type", "_key", "_what"];
    if (_type in _types && {(_settings get _key) isEqualTo []}) exitWith { _missing = _what };
} forEach [["boat", "boatClassnames", "boat"], ["truck", "truckClassnames", "truck"], ["carry", "muleClassnames", "mule"]];
if (_missing isNotEqualTo "") exitWith {
    [format ["%1 has no valid %2 classnames, so it was skipped.", _label, _missing]] call RW_fnc_warn;
    nil
};

_settings set ["packClassnames", (_settings get "packClassnames") select {
    private _ok = isClass (configFile >> "CfgVehicles" >> _x) && {getNumber (configFile >> "CfgVehicles" >> _x >> "isbackpack") == 1};
    if (!_ok) then {
        [format ["%1 pack class '%2' is not a backpack class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _ok
}];

_settings set ["packItems", (_settings get "packItems") select {
    private _ok = isClass (configFile >> "CfgMagazines" >> _x) || {isClass (configFile >> "CfgWeapons" >> _x)};
    if (!_ok) then {
        [format ["%1 pack item '%2' is not a magazine or item class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _ok
}];

if !(isClass (configFile >> "CfgWeapons" >> (_settings get "pistolClassname"))) then {
    [format ["%1 pistol '%2' does not exist, so hgun_Pistol_01_F is used.", _label, _settings get "pistolClassname"]] call RW_fnc_warn;
    _settings set ["pistolClassname", "hgun_Pistol_01_F"];
};
if !(isClass (configFile >> "CfgMagazines" >> (_settings get "pistolMagazine"))) then {
    [format ["%1 pistol magazine '%2' does not exist, so 10Rnd_9x21_Mag is used.", _label, _settings get "pistolMagazine"]] call RW_fnc_warn;
    _settings set ["pistolMagazine", "10Rnd_9x21_Mag"];
};

_settings set ["cargoItems", [_settings get "cargoItems", _label] call RW_fnc_parseCargo];

_settings
