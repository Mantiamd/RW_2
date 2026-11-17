/*
    Arms one Ambient Sound zone. Server only.
    Deviation: there is no asSpawn and no asReport. A zone plays a sound and writes no campaign result. The ID is
    still claimed so it cannot collide with one that does.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};
if !([_id, "Ambient Sound"] call RW_fnc_claimId) exitWith {};

private _zone = createHashMapFromArray [
    ["id", _id],
    ["pos", _pos],
    ["settings", _settings]
];

// Local to the server. Engine height is unlimited because it is centred on the ground; asSource applies the
// ceiling with RW_fnc_hbContains, which rises from the ground instead.
private _side = ["EAST", "WEST", "GUER", "CIV"] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
private _trigger = createTrigger ["EmptyDetector", _pos, false];
_trigger setTriggerArea [_settings get "radius", _settings get "radius", 0, false, -1];
_trigger setTriggerActivation [_side, "PRESENT", true];
_trigger setVariable ["RW_as_zone", _zone];
_trigger setVariable ["RW_as_last", -9999];
_trigger setTriggerStatements [
    "time >= ((thisTrigger getVariable ['RW_as_last', -9999]) + (((thisTrigger getVariable 'RW_as_zone') get 'settings') get 'cooldown')) && {!isNull ([thisList, thisTrigger getVariable 'RW_as_zone'] call RW_fnc_asSource)}",
    "[thisTrigger, thisList] call RW_fnc_asFire",
    ""
];

if (_settings get "debug") then {
    [_id, [["circle", _pos, _settings get "radius", "ColorGreen"]]] call RW_fnc_dbDraw;
    diag_log format ["RW Ambient Sound '%1': zone at grid %2, radius %3 m.", _id, [_pos] call RW_fnc_posToGrid, _settings get "radius"];
};
