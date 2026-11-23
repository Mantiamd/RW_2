/*
    Client: moves the player to a catalog entry's site. "site" lands on dry ground next to it. "near" lands just
    outside its trigger radius (plus 150 m) on the side the player is coming from, so the system spawns as you walk in.
    "hub" returns to the Home Base.
*/
params [["_key", "", [""]], ["_mode", "near", [""]]];

private _center = [];
private _distance = 0;

private _entry = [_key] call RWT_fnc_entry;
if (_mode == "hub") then {
    _center = getMarkerPos "respawn_west";
} else {
    if (isNil "_entry") then { _entry = createHashMap };
    _center = [_entry] call RWT_fnc_sitePos;
    if (_mode == "near" && {_center isNotEqualTo []}) then {
        private _instruction = [_entry get "instruction"] call RW_fnc_pairsToHashMap;
        _distance = (_instruction getOrDefault ["triggerRadius", 300]) + 150;
    };
};

if (_center isEqualTo [] || {_center isEqualTo [0, 0, 0]}) exitWith {
    systemChat format ["RW Test: '%1' has no site to teleport to.", _key];
};

private _target = if (_distance > 0) then { _center getPos [_distance, _center getDir player] } else { _center };
// Dry, not too steep, clear of objects; falls back to the target itself when nothing within 150 m fits.
private _safe = [_target, 0, 150, 2, 0, 0.5, 0, [], [_target, _target]] call BIS_fnc_findSafePos;

if (vehicle player != player) then { moveOut player };
player setPosATL [_safe select 0, _safe select 1, 0];
systemChat format ["RW Test: teleported to grid %1 (%2).", [getPosATL player] call RW_fnc_posToGrid, ["onto the site", format ["%1 m out", round _distance]] select (_distance > 0)];
