/*
    Gives _unit a new roll of _filmClass for the photo just taken, shows _text, and tells the server the roll's
    magazine ID, which is how the server tracks the roll and the Intel Turn-In recognises it. Runs on the
    photographer's machine, because the unit must be local to add a magazine and the new ID is known there at once.
    Sent by RW_fnc_phPhoto.
*/
params [["_filmClass", "", [""]], ["_unit", objNull, [objNull]], ["_text", "", [""]]];

if (isNull _unit || {!local _unit}) exitWith {};

private _id = "";
if (_filmClass isNotEqualTo "" && {_unit canAdd _filmClass}) then {
    private _before = [_unit] call RW_fnc_phFilmIds;
    _unit addMagazine _filmClass;
    _id = (([_unit] call RW_fnc_phFilmIds) - _before) param [0, ""];
};

hint (["You have no room for the film, so the photo was not kept.", _text] select (_id isNotEqualTo ""));

[_unit, _id] remoteExec ["RW_fnc_phRecord", 2];
