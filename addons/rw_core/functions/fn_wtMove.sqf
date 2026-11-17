/*
    Moves a climbing player from their current height to _toZ metres above the ground over _duration seconds while
    every machine plays _move on them. The player stays at _toZ afterwards. Moves the invisible anchor that
    RW_fnc_wtClimb attached the player to, never the player: attaching or turning the player every frame restarts
    their animation, so the ladder animation would never play. Runs on the player's machine.
*/
params [["_player", objNull, [objNull]], ["_toZ", 0, [0]], ["_duration", 1, [0]], ["_move", "", [""]]];

private _anchor = _player getVariable ["RW_wiretap_anchor", objNull];
if (isNull _anchor) exitWith {};

private _old = _player getVariable ["RW_wiretap_pfh", -1];
if (_old >= 0) then { [_old] call CBA_fnc_removePerFrameHandler };

// switchMove only changes the animation on the machine that runs it.
[_player, _move] remoteExec ["switchMove", 0];

private _fromZ = (getPosATL _anchor) select 2;

private _pfh = [{
    params ["_args", "_handle"];
    _args params ["_player", "_anchor", "_fromZ", "_toZ", "_start", "_duration"];
    private _t = ((diag_tickTime - _start) / (_duration max 0.01)) min 1;
    private _pos = getPosATL _anchor;
    _pos set [2, _fromZ + (_toZ - _fromZ) * _t];
    _anchor setPosATL _pos;
    if (_t >= 1) then {
        [_handle] call CBA_fnc_removePerFrameHandler;
        _player setVariable ["RW_wiretap_pfh", -1];
    };
}, 0, [_player, _anchor, _fromZ, _toZ, diag_tickTime, _duration]] call CBA_fnc_addPerFrameHandler;

_player setVariable ["RW_wiretap_pfh", _pfh];
