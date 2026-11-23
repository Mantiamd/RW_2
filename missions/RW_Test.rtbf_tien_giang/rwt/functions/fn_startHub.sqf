/*
    Server: spawns every catalog entry marked auto (the hub facilities) once at mission start, in catalog order.
    Home Base comes first, because HVT, POW and Brightlight refuse to spawn without one.
*/
if (!isServer) exitWith {};

{
    {
        if (_x getOrDefault ["auto", false]) then {
            // Called rather than spawned so each finishes, warnings counted, before the next starts.
            [_x get "key", [], 0] call RWT_fnc_spawn;
        };
    } forEach (_x select 2);
} forEach (call RWT_fnc_catalog);

RWT_hubReady = true;
publicVariable "RWT_hubReady";
