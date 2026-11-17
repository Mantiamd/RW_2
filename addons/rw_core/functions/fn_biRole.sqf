/*
    Decides what a building is for from its model path. The first matching role wins, and the order is
    deliberate: a ruined house and a bunker with indoor positions are not homes. A model that matches
    nothing is a home only when it has at least one roofed position, because that is what a civilian can sleep in.
*/
params [["_model", "", [""]], ["_roofed", 0, [0]]];

private _name = toLower _model;
private _rules = [
    ["worship", ["church", "chapel", "pagoda", "temple", "shrine"]],
    ["well", ["well"]],
    ["market", ["market", "stall", "bazaar", "shop"]],
    ["storage", ["barn", "warehouse", "shed", "storehouse", "granary"]],
    ["military", ["bunker", "fortress", "pillbox", "watchtower", "guardtower", "guardhouse"]],
    ["ruin", ["ruin", "wreck"]]
];

private _role = "";
{
    _x params ["_candidate", "_words"];
    if (_role isEqualTo "" && {_words findIf { _name find _x >= 0 } != -1}) then {
        _role = _candidate;
    };
} forEach _rules;

if (_role isEqualTo "") then {
    _role = ["other", "home"] select (_roofed > 0);
};

_role
