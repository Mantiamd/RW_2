/*
    Starts tracking one body or bag for the Remains system: tags its object with the row's id (RW_rm_id, public,
    so every machine and the next export see it), keeps a body from the garbage collector, and adds the entry to
    RW_rm_tracked. _entry holds the row's keys and obj (RW_fnc_moduleRemains). An entry whose obj is null is a row
    that couldn't be put back; it is listed unchanged. Server only.
*/
params [["_entry", createHashMap, [createHashMap]]];

if (!isServer || {isNil "RW_rm_tracked"}) exitWith {};

private _obj = _entry getOrDefault ["obj", objNull];
_entry set ["obj", _obj];
if (!isNull _obj) then {
    _obj setVariable ["RW_rm_id", _entry get "id", true];
    if (_obj isKindOf "CAManBase") then { removeFromRemainsCollector [_obj] };
};

RW_rm_tracked pushBack _entry;
