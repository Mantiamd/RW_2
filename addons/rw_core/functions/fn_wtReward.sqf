/*
    Gives _player the reward item of a retrieved Wiretap. With no room for it, it is left on the ground at the foot of
    _pole, because the line gives only one. Runs on the player's machine, where the inventory is local. Sent by
    RW_fnc_wtRetrieve.
*/
params [["_pole", objNull, [objNull]], ["_player", objNull, [objNull]], ["_reward", "", [""]]];

if (isNull _player || {!local _player} || {_reward isEqualTo ""}) exitWith {};

private _isMagazine = isClass (configFile >> "CfgMagazines" >> _reward);

// true: only room in the uniform, vest or pack counts, not the total load (see RW_fnc_phFilm).
if (_player canAdd [_reward, 1, true]) exitWith {
    if (_isMagazine) then { _player addMagazine _reward } else { _player addItem _reward };
    hint "Wiretap retrieved. Take the intel to a turn-in point.";
};

// He is still at the top of the pole, so the spot is worked out from its foot, on the side he climbed.
private _spot = getPosATL _player;
if (!isNull _pole) then { _spot = (getPosATL _pole) getPos [1, _pole getDir _player] };
_spot set [2, 0];
private _holder = createVehicle ["GroundWeaponHolder", _spot, [], 0, "CAN_COLLIDE"];
_holder setPosATL _spot;
if (_isMagazine) then { _holder addMagazineCargoGlobal [_reward, 1] } else { _holder addItemCargoGlobal [_reward, 1] };
hint "Wiretap retrieved. You have no room for the intel, so it is on the ground at the foot of the pole. Take it to a turn-in point.";
