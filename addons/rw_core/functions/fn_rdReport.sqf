/*
    Records the Radio result under the fixed ID "radio". Called whenever it changes.

    batteries are [radio ID, seconds] pairs so the next import can send them back. Talk time is not recorded,
    so a patrol's running total starts over on every mission restart.
*/
if (!isServer || {isNil "RW_rd_result"} || {isNil "RW_rd_batteries"}) exitWith {};

private _batteries = [];
{ _batteries pushBack [_x, RW_rd_batteries get _x] } forEach keys RW_rd_batteries;

["radio", [
    ["type", "radio"],
    ["batteries", _batteries],
    ["batteriesReplaced", RW_rd_result get "batteriesReplaced"],
    ["patrols", RW_rd_result get "patrols"],
    ["hunts", RW_rd_result get "hunts"],
    ["kia", RW_rd_result get "kia"],
    ["enemyKilled", RW_rd_result get "enemyKilled"],
    ["contacts", RW_rd_result get "contacts"]
]] call RW_fnc_setResult;
