/*
    Strips one man, puts him in his own group of the unit side, and attaches a server-local trigger.
    The hold (no walk, forced stance, no weapon) is applied where he is local. The trigger stays on the server
    and calls RW_fnc_bcTry when the trigger side is present. Server only.
*/
params [["_unit", objNull, [objNull]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer || {isNull _unit} || {!alive _unit}) exitWith {};
if (_unit getVariable ["RW_bc_ready", false]) exitWith {};

_unit setVariable ["RW_bc_ready", true, true];
_unit setVariable ["RW_bc_armed", false, true];
_unit setVariable ["RW_bc_side", _settings get "unitSide", true];
_unit setVariable ["RW_bc_hold", _settings get "disableMovement", true];
_unit setVariable ["RW_bc_stand", _settings get "forceStanding", true];

// The owner applies the disguise. Passing the values avoids waiting for the public variables to arrive.
private _hold = ["hold", _unit, _settings get "unitSide", _settings get "disableMovement", _settings get "forceStanding"];
if (local _unit) then { _hold call RW_fnc_bcTry } else { _hold remoteExec ["RW_fnc_bcTry", _unit] };

private _distance = _settings get "detectionDistance";
private _trigger = createTrigger ["EmptyDetector", getPosATL _unit];
// The trigger rides on him, so its height is measured from him: 10 m covers floors above and below, and a long
// detection distance on a slope needs at least that much so a man uphill or downhill is not missed.
_trigger setTriggerArea [_distance, _distance, 0, false, 10 max _distance];

private _activation = switch (_settings get "triggerSide") do {
    case "east": { "EAST" };
    case "west": { "WEST" };
    case "independent": { "GUER" };
    case "civilian": { "CIV" };
    default { "WEST" };
};
// Repeating, so a failed roll is tried again the next time the side leaves and comes back.
_trigger setTriggerActivation [_activation, "PRESENT", true];
// A Covert Disguise player does not look like a target, whether or not the engine lists a captive man.
_trigger setTriggerStatements ["this && {thisList findIf { !(_x getVariable ['RW_cd_disguised', false]) } != -1}", "[thisTrigger] call RW_fnc_bcTry", ""];
_trigger attachTo [_unit];
_trigger setVariable ["RW_bc_unit", _unit];
_trigger setVariable ["RW_bc_settings", _settings];
_unit setVariable ["RW_bc_trigger", _trigger];

// Without him the trigger would be evaluated for the rest of the mission. MPKilled, because he may be local to a
// headless client; the trigger is only known here.
_unit addMPEventHandler ["MPKilled", {
    params ["_unit"];
    if (isServer) then { deleteVehicle (_unit getVariable ["RW_bc_trigger", objNull]) };
}];
_unit addEventHandler ["Deleted", { deleteVehicle ((_this select 0) getVariable ["RW_bc_trigger", objNull]) }];

if (_settings get "debug") then {
    diag_log format ["RW Bad Civi '%1': %2 (%3) will draw %4 within %5 m of %6.",
        _settings getOrDefault ["id", ""], name _unit, typeOf _unit, _settings get "weapon", _distance, _settings get "triggerSide"];
};
