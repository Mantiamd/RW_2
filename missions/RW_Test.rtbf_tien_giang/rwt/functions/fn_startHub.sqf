/*
    Server: spawns every catalog entry marked auto (the hub facilities) once at mission start, in catalog order.
    Home Base comes first, because HVT, POW and Brightlight refuse to spawn without one.
    It waits for Campaign Core to finish loading rw_import.txt (at most 60 s) and skips an entry whose ID the import
    has already claimed: an import file with hub entries of its own (test_all, sr71) brings its own hub, and spawning
    the catalog's beside it only raised "ID ... is already used" warnings.
*/
if (!isServer) exitWith {};

private _deadline = time + 60;
waitUntil { sleep 0.5; (missionNamespace getVariable ["RW_core_importDone", false]) || {time > _deadline} };
private _claimed = missionNamespace getVariable ["RW_core_ids", createHashMap];

{
    {
        if (_x getOrDefault ["auto", false]) then {
            private _id = ([+(_x getOrDefault ["instruction", []])] call RW_fnc_pairsToHashMap) getOrDefault ["id", ""];
            if (_id isNotEqualTo "" && {_id in _claimed}) then {
                diag_log format ["RWT hub: '%1' not spawned, rw_import.txt already has ID '%2' (%3).", _x get "key", _id, _claimed get _id];
            } else {
                // Called rather than spawned so each finishes, warnings counted, before the next starts.
                [_x get "key", [], 0] call RWT_fnc_spawn;
            };
        };
    } forEach (_x select 2);
} forEach (call RWT_fnc_catalog);

RWT_hubReady = true;
publicVariable "RWT_hubReady";
