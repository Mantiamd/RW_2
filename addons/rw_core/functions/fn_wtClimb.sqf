/*
    Runs a player's climb up a wiretap pole, the work at the top and the climb down, each as an ACE progress bar.
    Mode "place" plants a tap and "retrieve" takes it off; the server records either when the work bar completes.
    Poles have no engine ladder, so the climb is scripted: the player holsters their weapon, stands 0.5 m from the pole
    on the side they came from, is attached to an invisible anchor there and rises and falls with it (RW_fnc_wtMove)
    while playing the ladder animations.
    Cancelling at any point climbs back down; cancelling the climb down drops the player straight to the ground.
    The progress bars allow isNotOnLadder, because ACE otherwise cancels any bar while a ladder animation plays.
    Runs on the player's machine. _holstered is set when this calls itself after the weapon is away.
*/
params [["_pole", objNull, [objNull]], ["_player", objNull, [objNull]], ["_mode", "place", [""]], ["_holstered", false, [false]]];

if (!hasInterface || {isNull _pole} || {_player != player}) exitWith {};

private _config = _pole getVariable "RW_wiretap_config";
if (isNil "_config") exitWith {};
_config params ["_tapItem", "", "", "_speed", "_work", "_height"];

if (!_holstered) exitWith {
    _player setVariable ["RW_wiretap_climbing", true];
    private _armed = currentWeapon _player isNotEqualTo "";
    _player action ["SwitchWeapon", _player, _player, 100];
    // The holster animation finishes well after currentWeapon and animationState report no weapon, and starting the
    // ladder animation cuts it short, so an armed player gets a fixed time to sling their weapon.
    [{
        params ["_pole", "_player", "_mode"];
        [_pole, _player, _mode, true] call RW_fnc_wtClimb;
    }, [_pole, _player, _mode], [0, 2] select _armed] call CBA_fnc_waitAndExecute;
};

if (!alive _player) exitWith { _player setVariable ["RW_wiretap_climbing", false] };

private _origin = getPosATL _player;
private _polePos = getPosATL _pole;
private _angle = _polePos getDir _player;
private _spot = _polePos getPos [0.5, _angle];
_spot set [2, 0];

private _anchor = createVehicle ["Land_HelipadEmpty_F", _spot, [], 0, "CAN_COLLIDE"];
_anchor setPosATL _spot;
_anchor setDir (_angle + 180);
_player setPosATL _spot;
_player attachTo [_anchor];
_player setDir 0;
_player setVariable ["RW_wiretap_anchor", _anchor];

// The player's feet stop about two metres below where the wires leave the pole, so their hands reach it.
private _top = (_height - 2) max 0.5;

// A dead player would otherwise stay attached to the anchor.
_player setVariable ["RW_wiretap_killedEh", _player addEventHandler ["Killed", {
    params ["_unit"];
    private _pfh = _unit getVariable ["RW_wiretap_pfh", -1];
    if (_pfh >= 0) then { [_pfh] call CBA_fnc_removePerFrameHandler };
    detach _unit;
    deleteVehicle (_unit getVariable ["RW_wiretap_anchor", objNull]);
}]];

// Detaches the player at the foot of the pole and undoes the climb.
private _fnc_finish = {
    params ["_player", "_origin"];
    private _pfh = _player getVariable ["RW_wiretap_pfh", -1];
    if (_pfh >= 0) then { [_pfh] call CBA_fnc_removePerFrameHandler };
    _player removeEventHandler ["Killed", _player getVariable ["RW_wiretap_killedEh", -1]];
    detach _player;
    deleteVehicle (_player getVariable ["RW_wiretap_anchor", objNull]);
    if (alive _player) then {
        _player setPosATL _origin;
        [_player, ""] remoteExec ["switchMove", 0];
    };
    { _player setVariable [_x, nil] } forEach ["RW_wiretap_anchor", "RW_wiretap_pfh", "RW_wiretap_killedEh"];
    _player setVariable ["RW_wiretap_climbing", false];
};

// Climbs down from wherever the player is on the pole.
private _fnc_descend = {
    params ["_player", "_origin", "_speed", "_fnc_finish"];
    if (!alive _player) exitWith { [_player, _origin] call _fnc_finish };
    private _height = (getPosATL (_player getVariable ["RW_wiretap_anchor", objNull])) select 2;
    private _time = (_height / _speed) max 0.5;
    [_player, 0, _time, "LadderCivilDownLoop"] call RW_fnc_wtMove;
    [_time, [_player, _origin, _fnc_finish], {
        (_this select 0) params ["_player", "_origin", "_fnc_finish"];
        [_player, _origin] call _fnc_finish;
    }, {
        (_this select 0) params ["_player", "_origin", "_fnc_finish"];
        [_player, _origin] call _fnc_finish;
    }, "Climbing down", {true}, ["isNotOnLadder"]] call ace_common_fnc_progressBar;
};

private _climbTime = _top / _speed;
[_player, _top, _climbTime, "LadderCivilUpLoop"] call RW_fnc_wtMove;

private _args = [_pole, _player, _mode, _tapItem, _speed, _work, _origin, _fnc_finish, _fnc_descend];

[_climbTime, _args, {
    (_this select 0) params ["_pole", "_player", "_mode", "_tapItem", "_speed", "_work", "_origin", "_fnc_finish", "_fnc_descend"];
    [_player, "LadderCivilStatic"] remoteExec ["switchMove", 0];

    [_work, _this select 0, {
        (_this select 0) params ["_pole", "_player", "_mode", "_tapItem", "_speed", "", "_origin", "_fnc_finish", "_fnc_descend"];
        if (_mode == "place") then {
            // Taken only now, so cancelling the climb never costs the player their tap.
            if (_tapItem isNotEqualTo "") then {
                if (isClass (configFile >> "CfgMagazines" >> _tapItem)) then {
                    _player removeMagazine _tapItem;
                } else {
                    _player removeItem _tapItem;
                };
            };
            [_pole, _player] remoteExec ["RW_fnc_wtPlace", 2];
        } else {
            [_pole, _player] remoteExec ["RW_fnc_wtRetrieve", 2];
        };
        [_player, _origin, _speed, _fnc_finish] call _fnc_descend;
    }, {
        (_this select 0) params ["", "_player", "", "", "_speed", "", "_origin", "_fnc_finish", "_fnc_descend"];
        hint "Wiretap cancelled.";
        [_player, _origin, _speed, _fnc_finish] call _fnc_descend;
    }, ["Placing wiretap", "Retrieving wiretap"] select (_mode == "retrieve"), {true}, ["isNotOnLadder"]] call ace_common_fnc_progressBar;
}, {
    (_this select 0) params ["", "_player", "", "", "_speed", "", "_origin", "_fnc_finish", "_fnc_descend"];
    hint "Wiretap cancelled.";
    [_player, _origin, _speed, _fnc_finish] call _fnc_descend;
}, "Climbing pole", {true}, ["isNotOnLadder"]] call ace_common_fnc_progressBar;
