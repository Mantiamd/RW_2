/*
    Gives the reason RW_2 is about to delete men or vehicles a system spawned, for the "RW Despawn" line the delete
    writes (RW_fnc_tagLog), so a replay check reads it as removed by RW_2 rather than stuck or killed. Call it just
    before the delete. _reason is one short word, for example "cache" or "lrDespawn". _things holds groups, units or
    vehicles; a group gives its men, and a vehicle gives its crew. Server only.
*/
params [["_reason", "", [""]], ["_things", [], [[]]]];

if (!isServer) exitWith {};

{
    if (_x isEqualType grpNull) then {
        { _x setVariable ["RW_goneWhy", _reason] } forEach units _x;
    } else {
        if (!isNull _x) then {
            _x setVariable ["RW_goneWhy", _reason];
            { _x setVariable ["RW_goneWhy", _reason] } forEach crew _x;
        };
    };
} forEach _things;
