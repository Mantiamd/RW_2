/*
    Gives _unit a roll of _filmClass holding the photo of _target and tells the server the roll's magazine ID, which
    is how the Intel Turn-In recognises it. Runs on the photographer's machine, because the unit must be local to add
    a magazine and the new ID is known there at once. Sent by RW_fnc_phPhoto.
*/
params [["_target", objNull, [objNull]], ["_filmClass", "", [""]], ["_unit", objNull, [objNull]]];

if (isNull _unit || {!local _unit}) exitWith {};

private _id = "";
if (_unit canAdd _filmClass) then {
    private _before = [_unit] call RW_fnc_phFilmIds;
    _unit addMagazine _filmClass;
    _id = (([_unit] call RW_fnc_phFilmIds) - _before) param [0, ""];
};

if (_id isEqualTo "") then {
    hint "You have no room for the film, so the photo was not kept.";
} else {
    hint "Photo taken. Take the film to an intel turn-in point.";
};

[_target, _unit, _id] remoteExec ["RW_fnc_phRecord", 2];
