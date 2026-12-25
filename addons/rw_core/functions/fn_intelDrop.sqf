/*
    Rolls each unit for intel with the settings from RW_fnc_intelDropSettings and puts one random intel item in the
    uniform, vest or backpack of each carrier that passes. Units are rolled once, when they spawn, so players find
    the intel by searching bodies or captives. _label names the owner in debug logs, for example "Foot Patrol 'FP1'".
    Server only; the units must still be local to the server, as they are right after spawning.
*/
params [["_units", [], [[]]], ["_settings", createHashMap, [createHashMap]], ["_label", "", [""]]];

if (!isServer) exitWith {};

private _chance = _settings getOrDefault ["intelChance", 0];
private _items = _settings getOrDefault ["intelItems", []];
if (_chance <= 0 || {_items isEqualTo []}) exitWith {};

private _carriers = _settings get "intelCarriers";
private _debug = _settings getOrDefault ["debug", false];

{
    // A logistics load passes its men again when it takes on more, and each man has one roll.
    if (_x getVariable ["RW_intel_rolled", false]) then { continue };
    _x setVariable ["RW_intel_rolled", true];
    // The carrier list is lower case, as RW_fnc_readSettings returns every list.
    if ((_carriers isEqualTo [] || {(toLower typeOf _x) in _carriers}) && {random 100 < _chance}) then {
        private _item = selectRandom _items;
        private _container = switch (true) do {
            case (_x canAddItemToUniform _item): { _x addItemToUniform _item; "uniform" };
            case (_x canAddItemToVest _item): { _x addItemToVest _item; "vest" };
            case (_x canAddItemToBackpack _item): { _x addItemToBackpack _item; "backpack" };
            default { "" };
        };
        if (_debug) then {
            diag_log format ["RW %1: %2 (%3) %4.", _label, name _x, typeOf _x,
                [format ["carries intel %1 in its %2", _item, _container], format ["has no room for intel %1", _item]] select (_container isEqualTo "")];
        };
    };
} forEach _units;
