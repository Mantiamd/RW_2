/*
    Records every saved player under the fixed ID "players". Called whenever the set changes, and again from
    the export after the connected players have been refreshed. Rows are sorted by UID so two exports of the
    same session come out in the same order.
*/
if (!isServer) exitWith {};
if (isNil "RW_pp_players") exitWith {};

private _rows = [];
{
    private _record = RW_pp_players get _x;
    _rows pushBack [
        ["uid", _record get "uid"],
        ["name", _record get "name"],
        ["side", _record get "side"],
        ["pos", _record get "pos"],
        ["dir", _record get "dir"],
        ["loadout", _record get "loadout"]
    ];
} forEach keys RW_pp_players;
_rows sort true;

["players", [
    ["type", "playerPersistence"],
    ["players", _rows]
]] call RW_fnc_setResult;
