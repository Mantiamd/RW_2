/*
    Splits parsed composition entries into [objects, traps]. A trap is an entry whose classname is one of
    RW_fnc_btClasses. Matching ignores case. Pure: it does not check that the class exists.
*/
params [["_entries", [], [[]]]];

private _classes = (call RW_fnc_btClasses) apply { toLower _x };
private _objects = [];
private _traps = [];
{
    if ((toLower (_x param [0, ""])) in _classes) then {
        _traps pushBack _x;
    } else {
        _objects pushBack _x;
    };
} forEach _entries;

[_objects, _traps]
