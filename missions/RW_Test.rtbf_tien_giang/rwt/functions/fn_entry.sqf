/*
    Returns the catalog entry hashmap with the given key, or nil when there is none.
*/
params [["_key", "", [""]]];

private _found = nil;
{
    private _match = (_x select 2) findIf { (_x get "key") isEqualTo _key };
    if (_match != -1) exitWith { _found = (_x select 2) select _match };
} forEach (call RWT_fnc_catalog);

if (isNil "_found") exitWith { nil };
_found
