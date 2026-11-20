/*
    Reads the intel drop settings shared by every system that spawns enemy AI, from an Eden module (object) or an
    import instruction (hashmap), so each system's parser merges the same settings. Returns a hashmap with
    "intelChance" (percent), "intelCarriers" (unit classnames; empty means every unit the system spawns) and
    "intelItems" (item or magazine classnames, repeated for weight). Applied with RW_fnc_intelDrop.
    _label names the owner in warnings, for example "Foot Patrol 'FP1'".
    _chanceDefault and _carriersDefault are the values used when the source leaves them out. Other systems keep
    0 and an empty carrier list. Radio passes its own.
*/
params ["_source", ["_label", "", [""]], ["_chanceDefault", 0, [0]], ["_carriersDefault", [], [[]]]];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
// A system passes its own chance and carriers when its Eden defaults differ from the shared ones.
private _spec = [
    ["intelChance", "IntelChance", _chanceDefault],
    ["intelCarriers", "IntelCarriers", _carriersDefault],
    ["intelItems", "IntelItems", [
        "rw_inv_enemy_map_01", "rw_inv_enemy_map_02", "rw_inv_enemy_map_03", "rw_inv_enemy_map_04", "rw_inv_enemy_map_05",
        "rw_inv_enemy_map_06", "rw_inv_enemy_map_07", "rw_inv_enemy_map_08", "rw_inv_enemy_map_09", "rw_inv_enemy_map_10",
        "rw_inv_infil_card_1", "rw_inv_infil_card_2", "rw_inv_infil_card_3", "rw_inv_infil_card_4",
        "rw_inv_ledger",
        "rw_inv_officer_id_1", "rw_inv_officer_id_2", "rw_inv_officer_id_3", "rw_inv_officer_id_4",
        "rw_inv_page"
    ]]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

private _chance = ((_settings get "intelChance") max 0) min 100;
_settings set ["intelChance", _chance];

// Weapons and backpacks don't fit in a uniform or vest, so only items and magazines can be carried as intel.
_settings set ["intelItems", (_settings get "intelItems") select {
    private _valid = isClass (configFile >> "CfgMagazines" >> _x)
        || {isClass (configFile >> "CfgGlasses" >> _x)}
        || {isClass (configFile >> "CfgWeapons" >> _x) && {!((getNumber (configFile >> "CfgWeapons" >> _x >> "type")) in [1, 2, 4])}};
    if (!_valid) then {
        [format ["%1 intel item '%2' is not an item or magazine class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
}];

private _items = _settings get "intelItems";
if (_chance > 0 && {_items isEqualTo []}) then {
    [format ["%1 has an intel chance but no valid intel items, so its units carry no intel.", _label]] call RW_fnc_warn;
};

// The Intel Turn-In accepts every class a system can drop, so it needs no item list of its own that could drift
// from these. Classes are lower case, as RW_fnc_readSettings returns every list.
if (isServer && {_chance > 0}) then {
    if (isNil "RW_intel_classes") then { RW_intel_classes = createHashMap };
    { RW_intel_classes set [_x, true] } forEach _items;
};

_settings
