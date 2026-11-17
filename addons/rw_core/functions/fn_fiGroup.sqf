/*
    Splits field cells into separate fields. Cells touch only by a shared edge, so a one-cell dike or
    track between two plots keeps them apart. Each cell is [gx, gy].
    Returns the fields sorted, and each field's cells sorted, so the same grid always exports in the same order.
*/
params [["_cells", [], [[]]]];

if (_cells isEqualTo []) exitWith { [] };

private _index = createHashMap;
{
    _index set [format ["%1_%2", _x select 0, _x select 1], _forEachIndex];
} forEach _cells;

private _seen = createHashMap;
private _groups = [];
for "_i" from 0 to (count _cells - 1) do {
    if !(_i in _seen) then {
        _seen set [_i, true];
        private _group = [_cells select _i];
        private _queue = [_i];
        private _head = 0;
        while {_head < count _queue} do {
            private _cell = _cells select (_queue select _head);
            _head = _head + 1;
            {
                private _key = format ["%1_%2", (_cell select 0) + (_x select 0), (_cell select 1) + (_x select 1)];
                private _next = _index get _key;
                if (!isNil "_next" && {!(_next in _seen)}) then {
                    _seen set [_next, true];
                    _queue pushBack _next;
                    _group pushBack (_cells select _next);
                };
            } forEach [[1, 0], [-1, 0], [0, 1], [0, -1]];
        };
        _group sort true;
        _groups pushBack _group;
    };
};

_groups sort true;
_groups
