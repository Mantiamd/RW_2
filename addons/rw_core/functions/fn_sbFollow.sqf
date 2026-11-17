/*
    Holds one unit under the helicopter on the machine that owns that unit, and stops holding them.

    The server does not teleport remote players. setPos from the server fights the owner's simulation, so the
    owner runs the follow and is also where allowDamage and the movement block have to run.

    _mode "start": _extra is meters below the helicopter (negative). The unit keeps their own facing.
    _mode "stop": _extra is "cargo", "ground", "stow" or "release". _cabin is the attach offset for a bodybag.
*/
params ["_mode", "_unit", "_heli", ["_extra", 0], ["_cabin", [0, 1.2, -0.8], [[]]]];

if (isNull _unit) exitWith {};
if (!local _unit) exitWith {
    _this remoteExec ["RW_fnc_sbFollow", _unit];
};

private _fnc_unhold = {
    params ["_unit"];
    private _pfh = _unit getVariable ["RW_sb_pfh", -1];
    if (_pfh isEqualType 0 && {_pfh >= 0}) then {
        [_pfh] call CBA_fnc_removePerFrameHandler;
    };
    _unit setVariable ["RW_sb_pfh", -1];
    _unit setVariable ["RW_sb_following", false];
    _unit allowDamage true;
    if (isPlayer _unit) then {
        [_unit, "blockMovement", "RW_sb", false] call ace_common_fnc_statusEffect_set;
    };
};

if (_mode == "start") exitWith {
    if (_unit getVariable ["RW_sb_following", false]) exitWith {};
    _unit setVariable ["RW_sb_following", true];
    _unit allowDamage false;
    // Walking is blocked. Looking and firing stay available, which is why the unit is not attachTo the helicopter.
    if (isPlayer _unit) then {
        [_unit, "blockMovement", "RW_sb", true] call ace_common_fnc_statusEffect_set;
    };
    // The owner places the unit. A setPos from the server fights a remote player's simulation.
    if (!isNull _heli) then {
        private _pos = getPosASL _heli;
        _unit setPosASL [_pos select 0, _pos select 1, (_pos select 2) + _extra];
    };

    private _pfh = [
        {
            params ["_args", "_handle"];
            _args params ["_unit", "_heli", "_offset"];
            if (isNull _unit || {!(_unit getVariable ["RW_sb_following", false])} || {isNull _heli} || {!alive _heli}) then {
                [_handle] call CBA_fnc_removePerFrameHandler;
                if (!isNull _unit) then {
                    _unit setVariable ["RW_sb_pfh", -1];
                    _unit setVariable ["RW_sb_following", false];
                    _unit allowDamage true;
                    if (isPlayer _unit) then {
                        [_unit, "blockMovement", "RW_sb", false] call ace_common_fnc_statusEffect_set;
                    };
                };
            } else {
                private _pos = getPosASL _heli;
                _unit setPosASL [_pos select 0, _pos select 1, (_pos select 2) + _offset];
            };
        },
        0,
        [_unit, _heli, _extra]
    ] call CBA_fnc_addPerFrameHandler;
    _unit setVariable ["RW_sb_pfh", _pfh];
};

[_unit] call _fnc_unhold;

switch (_extra) do {
    case "cargo": {
        if (!isNull _heli && {alive _heli} && {alive _unit} && {_heli emptyPositions "cargo" > 0}) then {
            _unit moveInCargo _heli;
            if (isPlayer _unit) then { hint "Pulled into the helicopter." };
        } else {
            if (!isNull _unit) then {
                private _ground = if (isNull _heli) then { getPosATL _unit } else { getPosATL _heli };
                _ground set [2, 0];
                _unit setPosATL _ground;
                if (isPlayer _unit) then { hint "No cabin seat. You were put on the ground." };
            };
        };
    };
    case "ground": {
        if (!isNull _unit) then {
            private _ground = if (isNull _heli) then { getPosATL _unit } else { getPosATL _heli };
            _ground set [2, 0];
            _unit setPosATL _ground;
        };
    };
    case "stow": {
        // Kept in the cabin instead of deleted, so the body and its gear can be taken back out.
        if (!isNull _unit && {!isNull _heli} && {alive _heli}) then {
            detach _unit;
            _unit attachTo [_heli, _cabin];
        };
    };
    default {
        if (!isNull _unit && {!isNull attachedTo _unit}) then { detach _unit };
    };
};
