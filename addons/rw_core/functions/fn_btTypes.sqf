/*
    The mine classes _settings allows, in a fixed order. A toggle whose class is missing is dropped, with a warning.
    Returns [] when every toggle is off or every class is missing. The small and large punji classes follow ACE's
    SOG damage split: vn_mine_punji_02 is the small pit and vn_mine_punji_01 is the large one.
*/
params ["_settings", ["_label", "", [""]]];

private _catalog = [
    ["punjiSmall", "vn_mine_punji_02", "small punji"],
    ["punjiLarge", "vn_mine_punji_01", "large punji"],
    ["toePopper", "vn_mine_m14", "toe-popper"],
    ["tripwireFrag", "vn_mine_tripwire_f1_02", "tripwire frag"],
    ["tripFlare", "vn_mine_tripwire_m49_02", "trip flare"]
];

private _classes = [];
{
    _x params ["_key", "_class", "_name"];
    if (_settings getOrDefault [_key, false]) then {
        if !(isClass (configFile >> "CfgVehicles" >> _class)) then {
            [format ["%1 %2 class '%3' does not exist, so that trap is left out.", _label, _name, _class]] call RW_fnc_warn;
        } else {
            _classes pushBack _class;
        };
    };
} forEach _catalog;

_classes
