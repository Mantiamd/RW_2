/*
    Returns true when this Reinforcements zone's comms are cut by a destroyed Destroy Comms site. The first time it
    is cut, the zone and the site both record it and report. A cut zone stays cut. Server only.
*/
params [["_zone", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]]];

if ((_zone get "commsCut") != "") exitWith { true };

private _comms = [_zone get "pos", _settings get "triggerRadius"] call RW_fnc_dcCut;
if (count _comms == 0) exitWith { false };

private _id = _zone get "id";
_zone set ["commsCut", _comms get "id"];
[_zone] call RW_fnc_rfReport;

(_comms get "zonesCut") pushBackUnique _id;
[_comms] call (_comms get "report");

if (_settings get "debug") then {
    diag_log format ["RW Reinforcements '%1': comms cut by Destroy Comms '%2', so it calls no more help.", _id, _comms get "id"];
    [_id, [["circle", _zone get "pos", _settings get "triggerRadius", "ColorGrey"]]] call RW_fnc_dbDraw;
};

true
