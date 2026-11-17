/*
    Returns true when a gun's crew can see the aircraft. Uses the VIEW geometry that AI vision uses, so canopy
    blocks it the same way. Three rays (centre, 3 m above and below) let an aircraft partly showing through a gap
    count as seen; a single centre ray kept guns firing blind at aircraft the game AI would engage itself.
*/
params [["_gun", objNull, [objNull]], ["_target", objNull, [objNull]]];

private _gunner = gunner _gun;
if (isNull _gunner || {isNull _target}) exitWith { false };

private _threshold = RW_aa_settings get "visThreshold";
private _from = eyePos _gunner;
private _to = aimPos _target;

private _visibility = 0;
{
    if (_visibility >= _threshold) exitWith {};
    _visibility = _visibility max ([_gun, "VIEW", _target] checkVisibility [_from, _to vectorAdd [0, 0, _x]]);
} forEach [0, 3, -3];

_visibility >= _threshold
