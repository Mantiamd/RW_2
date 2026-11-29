/*
    Picks the prints one group leaves: 0 boot, 1 tire sandal, 2 bare feet (RW_ft_textures). Any machine.
    "footwear" is auto, boot, sandal or bare. Auto: a Viet Cong group (any unit class or faction naming the NLF or
    VC, as the hssn NLF packs and SOG's vn_o_men_vc classes do) wears sandals or goes barefoot, 50/50 for the whole
    group; everyone else, the NVA included, wears boots.
    [_settings, _classes] call RW_fnc_ftFootwear -> NUMBER
*/
params [["_settings", createHashMap, [createHashMap]], ["_classes", [], [[]]]];

switch (_settings getOrDefault ["footwear", "auto"]) do {
    case "boot": { 0 };
    case "sandal": { 1 };
    case "bare": { 2 };
    default {
        // "nlf" anywhere, or "vc" as a whole underscore-separated word (vn_o_men_vc_01), in the class or its faction.
        private _fnc_isVc = { ((_this find "nlf") >= 0) || {(("_" + _this + "_") find "_vc_") >= 0} };
        private _vc = _classes findIf {
            (toLower _x) call _fnc_isVc || {(toLower getText (configFile >> "CfgVehicles" >> _x >> "faction")) call _fnc_isVc}
        } != -1;
        if (_vc) then { selectRandom [1, 2] } else { 0 }
    };
};
