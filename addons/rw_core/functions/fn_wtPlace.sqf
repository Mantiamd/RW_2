/*
    Records a tap planted on _pole by _player: the objective reaches half progress, a wire runs from the pole top to
    the tap on the ground away from the road, and the retrieve action opens once the retrieval delay has passed.
    _player is objNull when an imported objective starts tapped; its tap can be retrieved at once because a cycle has
    passed. Server only; sent by RW_fnc_wtClimb.
*/
params [["_pole", objNull, [objNull]], ["_player", objNull, [objNull]]];

if (!isServer || {isNull _pole}) exitWith {};

private _objective = _pole getVariable "RW_wiretap_objective";
if (isNil "_objective") exitWith {};
private _settings = _objective get "settings";

// Two players can finish on the same line at once; the tap item already left the second one's inventory.
if (!isNull _player && {(_objective get "tapped") || {(_objective get "status") == "retrieved"}}) exitWith {
    private _tapItem = _settings get "tapItem";
    if (_tapItem isNotEqualTo "") then {
        private _command = ["addItem", "addMagazine"] select (isClass (configFile >> "CfgMagazines" >> _tapItem));
        [_player, _tapItem] remoteExec [_command, _player];
    };
    ["This line is already tapped."] remoteExec ["hint", _player];
};

private _pos = getPosATL _pole;
private _ground = _pos getPos [_settings get "wireLength", _pole getVariable ["RW_wiretap_away", 0]];
_ground set [2, 0];
private _tapObjects = [[_pos select 0, _pos select 1, _settings get "poleHeight"], _ground] call RW_fnc_wtWire;

private _propClass = _settings get "tapGroundClass";
if (_propClass isNotEqualTo "") then {
    private _prop = createVehicle [_propClass, _ground, [], 0, "CAN_COLLIDE"];
    _prop setDir random 360;
    _prop setPosATL _ground;
    _tapObjects pushBack _prop;
};

_objective set ["tapped", true];
_objective set ["progress", [1, 2]];
_objective set ["tapObjects", _tapObjects];
_objective set ["tapGrid", [_pos] call RW_fnc_posToGrid];

if (!isNull _player) then {
    // Same callsign, clock and seconds as completedBy and completedAt, so the backend reads both the same way.
    private _hours = floor dayTime;
    private _minutes = floor ((dayTime - _hours) * 60);
    private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };
    _objective set ["tappedBy", groupId group _player];
    _objective set ["tappedAt", [["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]], ["seconds", round time]]];
};

private _delay = _settings get "retrievalDelay";
_pole setVariable ["RW_wiretap_tapped", true, true];
// CBA_missionTime is the same on every machine, so each client's retrieve action opens at the same moment.
_pole setVariable ["RW_wiretap_tappedAt", CBA_missionTime - ([0, _delay] select (isNull _player)), true];
{ _x setVariable ["RW_wiretap_state", "tapped", true] } forEach (_objective get "poles");

[_objective] call RW_fnc_wtReport;

if (!isNull _player) then {
    [format ["Wiretap placed. It can be retrieved in %1 minutes.", ceil (_delay / 60)]] remoteExec ["hint", _player];
};

if (_settings get "debug") then {
    diag_log format ["RW Wiretap '%1': tapped at grid %2 by %3.", _objective get "id", _objective get "tapGrid",
        [name _player, "import"] select (isNull _player)];
};
