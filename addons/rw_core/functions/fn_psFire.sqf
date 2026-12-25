/*
    Fires a POO Site's gun at its target grid in salvos until the gun is destroyed, its gunner is dead, or the
    "maxRounds" setting is reached (0 fires without limit). Each salvo lands within the "targetSpread" setting of
    the target. Rounds fired are counted by the gun's Fired handler in RW_fnc_psSpawn. Server only; run scheduled.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_gun", objNull, [objNull]]];

if (!isServer) exitWith {};

private _id = _objective get "id";
private _targetPos = _settings get "targetPos";

// Waits out the site's damage protection, so the gun never fires while players cannot destroy it.
sleep 10;
if (!alive _gun) exitWith {};

private _magazine = (getArtilleryAmmo [_gun]) param [0, ""];
if (_magazine == "") exitWith {
    [format ["POO Site '%1' gun %2 has no artillery ammunition, so it will not fire.", _id, typeOf _gun]] call RW_fnc_warn;
};
if !(_targetPos inRangeOfArtillery [[_gun], _magazine]) exitWith {
    [format ["POO Site '%1' gun %2 cannot reach target grid %3, so it will not fire.", _id, typeOf _gun, _objective get "targetGrid"]] call RW_fnc_warn;
};

private _salvoSize = _settings get "salvoSize";
private _interval = _settings get "salvoInterval";
private _maxRounds = _settings get "maxRounds";
private _spread = _settings get "targetSpread";
private _debug = _settings get "debug";

if (_debug) then {
    diag_log format ["RW POO Site '%1': firing %2 at grid %3, %4 rounds every %5 s.", _id, _magazine, _objective get "targetGrid", _salvoSize, _interval];
};

// Only its own crew: a player who takes the seat fires for himself.
while {alive _gun && {alive gunner _gun} && {gunner _gun in (_objective get "crew")}} do {
    private _fired = _objective get "roundsFired";
    if (_maxRounds > 0 && {_fired >= _maxRounds}) exitWith {};

    private _rounds = [_salvoSize, _salvoSize min (_maxRounds - _fired)] select (_maxRounds > 0);
    _gun doArtilleryFire [_targetPos getPos [random _spread, random 360], _magazine, _rounds];

    // A fixed rhythm sounds mechanical and makes the gun easy to time.
    sleep (_interval * (0.75 + random 0.5));

    // Rearmed every salvo, so the rounds limit is the only thing that ends the barrage.
    if (alive _gun) then { _gun setVehicleAmmo 1 };
};

if (_debug) then {
    diag_log format ["RW POO Site '%1': stopped firing after %2 rounds.", _id, _objective get "roundsFired"];
};
