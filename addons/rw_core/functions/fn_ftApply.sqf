/*
    Client: takes a batch of footprint changes from the server (RW_fnc_ftServerLoop, RW_fnc_ftSync).
    _adds is [[key, [x, y, dir, tiles, texture index]], ...]: new prints, or a print laid again in a cell, which
    replaces the old one there. _removes is keys of prints that are gone. A print drawn on this machine that
    changed or went is deleted here; RW_fnc_ftDraw draws the new one when the player is near it.
*/
params [["_adds", [], [[]]], ["_removes", [], [[]]]];

if (!hasInterface || {isNil "RW_ft_c"}) exitWith {};

private _fnc_undraw = {
    { deleteVehicle _x } forEach (RW_ft_obj getOrDefault [_this, []]);
    RW_ft_obj deleteAt _this;
};
{
    _x params ["_key", "_print"];
    _key call _fnc_undraw;
    RW_ft_c set [_key, _print];
} forEach _adds;
{
    _x call _fnc_undraw;
    RW_ft_c deleteAt _x;
} forEach _removes;
