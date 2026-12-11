/*
    Records the Remains result under the fixed ID "remains": remains is every body and bag still in the field,
    put-back ones included, at the position last read (RW_fnc_rmTick reads them all again before an export).
    removed lists each one imported or recorded this session that was recovered or is gone (RW_fnc_rmRemove).
    Both are sorted by id so two exports of the same session come out in the same order. With debug on, each one
    in the field is drawn as a debug map marker. Server only.
*/
if (!isServer || {isNil "RW_rm_tracked"}) exitWith {};

private _rows = RW_rm_tracked apply { [_x get "id", [_x] call RW_fnc_rmRow] };
_rows sort true;
private _removed = +RW_rm_removed;
_removed sort true;

["remains", [
    ["type", "remains"],
    ["remains", _rows apply { _x select 1 }],
    ["removed", _removed apply { _x select 1 }]
]] call RW_fnc_setResult;

if (RW_rm_debug) then {
    ["remains", RW_rm_tracked apply {
        ["icon", _x get "pos", "mil_dot", ["ColorRed", "ColorOrange"] select ((_x get "kind") isEqualTo "bag"),
            format ["%1 %2%3", _x get "id", _x get "kind", [" (not put back)", ""] select !(_x getOrDefault ["missing", false])]]
    }] call RW_fnc_dbDraw;
};
