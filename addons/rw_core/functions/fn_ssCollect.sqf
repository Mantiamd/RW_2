/*
    Fills one of _unit's empty cans with soil at the Soil Sample site _id: after an ACE progress bar the empty can is
    swapped for a full one, and the server is told the full can's magazine ID, which is how the Intel Turn-In
    recognises it. Runs on the player's machine, because the unit must be local to change its magazines and the new
    ID is known there at once. Called by the action from RW_fnc_ssSite.
*/
params [["_unit", objNull, [objNull]], ["_id", "", [""]]];

if (isNull _unit || {!local _unit} || {isNil "RW_soilSample_sites"}) exitWith {};

private _site = RW_soilSample_sites get _id;
if (isNil "_site") exitWith {};
_site params ["_pos", "_radius", "_emptyClass", "_fullClass", "_duration"];

_unit playMoveNow "AinvPknlMstpSnonWnonDnon_medic_1";

[_duration, [_unit, _id, _pos, _radius, _emptyClass, _fullClass], {
    (_this select 0) params ["_unit", "_id", "", "", "_emptyClass", "_fullClass"];

    // Taken only now, so cancelling never costs the player their can.
    if ((magazines _unit) findIf { _x == _emptyClass } == -1) exitWith {};
    _unit removeMagazine _emptyClass;

    private _canId = "";
    // true: only room in the uniform, vest or pack counts, not the total load (see RW_fnc_phFilm).
    if (_unit canAdd [_fullClass, 1, true]) then {
        private _before = [_unit] call RW_fnc_phFilmIds;
        _unit addMagazine _fullClass;
        _canId = (([_unit] call RW_fnc_phFilmIds) - _before) param [0, ""];
    };

    if (_canId isEqualTo "") exitWith {
        _unit addMagazine _emptyClass;
        hint "Your uniform, vest and pack are full, so no sample was taken.";
    };

    hint "Soil sample collected. Take the can to an intel turn-in point.";
    [_id, _unit, _canId] remoteExec ["RW_fnc_ssRecord", 2];
}, {
    hint "Soil sample cancelled.";
}, "Collecting soil sample", {
    (_this select 0) params ["_unit", "_id", "_pos", "_radius", "_emptyClass"];
    isNull objectParent _unit
        && {_unit distance2D _pos <= _radius}
        && {(magazines _unit) findIf { _x == _emptyClass } != -1}
        && {_id in RW_soilSample_sites}
}] call ace_common_fnc_progressBar;
