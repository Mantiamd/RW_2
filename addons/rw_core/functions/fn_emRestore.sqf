/*
    Puts one imported munition back, armed, the same way ACE creates a placed explosive. Pressure plates and
    tripwires are live as soon as they exist. The players' side knows where it is, so their AI avoid it, and the
    enemy does not. The owner link is kept on the record until the owner's unit asks for it. Returns the object,
    or objNull after a warning. Server only.
*/
params [["_row", createHashMap, [createHashMap]]];

if (!isServer) exitWith { objNull };

private _ammo = _row get "ammo";
private _explosive = _ammo createVehicle [0, 0, 0];
if (isNull _explosive) exitWith {
    [format ["Emplaced Munitions could not create '%1', so that munition was skipped.", _ammo]] call RW_fnc_warn;
    objNull
};

_explosive setPosATL (_row get "pos");
_explosive setVectorDirAndUp (_row get "vectorDirUp");

private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_row get "side"));
_side revealMine _explosive;

[
    _explosive,
    _row get "side",
    _row get "owner",
    _row get "detonator",
    _row get "magazine",
    _row get "trigger"
] call RW_fnc_emTrack;

if (missionNamespace getVariable ["RW_em_debug", false]) then {
    diag_log format ["RW Emplaced Munitions: restored %1 at %2%3.", _ammo, (_row get "pos") apply { round _x },
        [format [" for %1", _row get "owner"], ""] select ((_row get "owner") isEqualTo "")];
};

_explosive
