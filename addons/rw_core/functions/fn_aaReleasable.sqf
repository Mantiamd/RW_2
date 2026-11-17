/*
    Returns true when a gun may script fire at an aircraft. _mode is "blind" (not seen) or "aimed" (seen, beyond the
    game AI's range); visibility itself is decided by RW_fnc_aaGunTick. Checks the mode's setting and range, the
    gun's own overrides, the aircraft type and blacklist, ammo, and whether the turret can elevate that far.
    Hearing and the game AI's own engagement ignore these filters.
*/
params [["_gun", objNull, [objNull]], ["_target", objNull, [objNull]], ["_distance", 1e9, [0]], ["_mode", "blind", [""]]];

private _s = RW_aa_settings;

if (isNull _target) exitWith { false };
if (_gun getVariable ["RW_aa_noScriptFire", false]) exitWith { false };

private _range = -1;
if (_mode == "blind") then {
    if ((_s get "blindfire") && {!(_gun getVariable ["RW_aa_noBlindfire", false])}) then {
        // A gun already firing keeps going a little further, so it doesn't start and stop at the edge.
        private _firing = (_gun getVariable ["RW_aa_state", ""]) in ["BLINDFIRE", "AIMEDFIRE"];
        _range = (_s get "blindfireRange") * ([1, _s get "exitFactor"] select _firing);
    };
} else {
    if (_s get "aimedFire") then { _range = _s get "aimedRange" };
};
if (_distance > _range) exitWith { false };

private _type = typeOf _target;
if (((_s get "fireBlacklist") findIf { _type isKindOf _x }) != -1) exitWith { false };
private _allowed = switch ([_target] call RW_fnc_aaAirType) do {
    case "helo": { _s get "fireHelos" };
    case "plane": { _s get "firePlanes" };
    default { false };
};
if (!_allowed) exitWith { false };

if (!someAmmo _gun) exitWith { false };

private _info = [_gun] call RW_fnc_aaGunInfo;
private _rise = ((getPosASL _target) select 2) - ((getPosASL _gun) select 2);
private _elevation = asin ((_rise / (_distance max 1)) max -1 min 1);
_elevation <= (_info get "maxElev") - 2 && {_elevation >= (_info get "minElev") + 2}
