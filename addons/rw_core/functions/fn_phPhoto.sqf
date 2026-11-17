/*
    Accepts a photo of _target taken by _unit when the site has no film yet, and asks the photographer's machine to
    add the film. Only the first photo of a site gets film. Server only; sent by RW_fnc_phShot.
*/
params [["_target", objNull, [objNull]], ["_unit", objNull, [objNull]]];

if (!isServer || {isNull _target} || {isNull _unit}) exitWith {};

private _objective = _target getVariable "RW_photograph_objective";
if (isNil "_objective") exitWith {};
private _settings = _objective get "settings";

// The frame and line of sight need the photographer's view, so only the distance is checked again here. The slack
// covers movement while the message travels.
if (!alive _unit || {_unit distance _target > (_settings get "maxDistance") + 10}) exitWith {};

if ((_objective get "status") == "photographed" || {(_objective get "film") isNotEqualTo ""}) exitWith {
    ["This site has already been photographed."] remoteExec ["hint", _unit];
};

_objective set ["film", "pending"];
// A photographer who disconnects before the film is added would otherwise block the site for the rest of the mission.
[{ if ((_this get "film") == "pending") then { _this set ["film", ""] } }, _objective, 10] call CBA_fnc_waitAndExecute;

[_target, _settings get "filmClass", _unit] remoteExec ["RW_fnc_phFilm", _unit];
