/*
    Pays the rope out under one helicopter. The phase becomes "dropped" before the helper exists, so a second
    request cannot start a second rope. Crew use the drop altitude window. A player on foot uses that
    helicopter's ground radius and altitude band, and only a friendly AI pilot.
*/
params [["_heli", objNull, [objNull]], ["_caller", objNull, [objNull]]];

if (!isServer) exitWith {
    _this remoteExec ["RW_fnc_sbDrop", 2];
};
if (isNull _heli || {!alive _heli}) exitWith {};
if !(_heli getVariable ["RW_sb_enabled", false]) exitWith {};
if (_heli getVariable ["RW_sb_phase", "idle"] != "idle") exitWith {};

private _isCrew = false;
if (!isNull _caller) then {
    _isCrew = _caller == driver _heli || {
        (allTurrets _heli) findIf { _heli turretUnit _x == _caller } != -1
    };
};
private _isGround = false;
if (!isNull _caller && {vehicle _caller == _caller}) then {
    private _pilot = driver _heli;
    if (!isNull _pilot && {!isPlayer _pilot} && {([side group _caller, side group _pilot] call BIS_fnc_sideIsFriendly)}) then {
        private _alt = (getPosATL _heli select 2) - (getPosATL _caller select 2);
        _isGround = _caller distance2D _heli <= (_heli getVariable ["RW_sb_groundRadius", 50])
            && {_alt >= (_heli getVariable ["RW_sb_groundMin", 5])}
            && {_alt <= (_heli getVariable ["RW_sb_groundMax", 50])};
    };
};
if (isNull _caller || {!_isCrew && {!_isGround}}) exitWith {
    if (isPlayer _caller) then { ["You cannot drop that rope."] remoteExec ["hint", _caller] };
};

private _heightOk = true;
if (_isCrew) then {
    private _alt = (getPosATL _heli) select 2;
    _heightOk = _alt >= (_heli getVariable ["RW_sb_minHeight", 3]) && {_alt <= (_heli getVariable ["RW_sb_maxHeight", 35])};
};
if (!_heightOk) exitWith {
    ["Too high or too low to drop the rope."] remoteExec ["hint", _caller];
};

private _settings = _heli getVariable ["RW_sb_settings", createHashMap];
_heli setVariable ["RW_sb_phase", "dropped", true];
_heli setVariable ["RW_sb_load", []];
_heli setVariable ["RW_sb_attached", [], true];

private _pos = getPosATL _heli;
_pos set [2, 0];
private _helper = "RW_sb_Helper" createVehicle _pos;
_helper allowDamage false;
_helper setFuel 0;
_helper engineOn false;
hideObjectGlobal _helper;
_helper setPosATL _pos;
_helper setVelocity [0, 0, 0];

private _rope = ropeCreate [_heli, [0, 0, -1], _helper, [0, 0, 0], _settings getOrDefault ["ropeLength", 40]];
_heli setVariable ["RW_sb_helper", _helper];
_heli setVariable ["RW_sb_rope", _rope];
_heli setVariable ["RW_sb_anchorPos", _pos];

if (_heli getVariable ["RW_sb_debug", false]) then {
    private _owner = format ["%1:%2", _heli getVariable ["RW_sb_id", ""], netId _heli];
    [_owner, [["icon", getPosATL _heli, "mil_dot", "ColorWhite", "STABO dropped"]]] call RW_fnc_dbDraw;
    diag_log format ["RW STABO '%1': rope dropped.", _heli getVariable ["RW_sb_id", ""]];
};
if (isPlayer _caller) then { ["Rope out."] remoteExec ["hint", _caller] };

// The anchor waits until the helper has settled, but the break check starts now so the helicopter cannot
// fly the rope across the map before the anchor object exists. A roof can stop the helper short of the ground.
private _deadline = time + 8;
[
    {
        params ["_heli", "_helper", "_deadline"];
        if (isNull _heli || {!alive _heli} || {_heli getVariable ["RW_sb_phase", ""] != "dropped"} || {isNull _helper}) exitWith { true };
        (getPosATL _helper select 2) <= 0.5 || {time >= _deadline}
    },
    {
        params ["_heli", "_helper"];
        if (isNull _heli || {_heli getVariable ["RW_sb_phase", ""] != "dropped"} || {isNull _helper}) exitWith {};
        private _ground = getPosATL _helper;
        _heli setVariable ["RW_sb_anchorPos", _ground];
        private _settings = _heli getVariable ["RW_sb_settings", createHashMap];
        private _class = _settings getOrDefault ["anchorClass", "vn_prop_sandbag_01"];
        // A vest cannot be created on its own, so it sits in a holder that is the clip-in point.
        private _anchor = if (isClass (configFile >> "CfgVehicles" >> _class)) then {
            _class createVehicle _ground
        } else {
            private _holder = createVehicle ["WeaponHolderSimulated", _ground, [], 0, "CAN_COLLIDE"];
            if (!isNull _holder) then {
                _holder addItemCargoGlobal [_class, 1];
                if (itemCargo _holder isEqualTo []) then { _holder addWeaponCargoGlobal [_class, 1] };
            };
            _holder
        };
        if (isNull _anchor) exitWith {
            [format ["STABO '%1' could not place the anchor, so the rope has no clip-in point.", _heli getVariable ["RW_sb_id", ""]]] call RW_fnc_warn;
        };
        _anchor setPosATL _ground;
        _anchor enableSimulationGlobal false;
        _anchor allowDamage false;
        _anchor setVariable ["RW_sb_heli", _heli, true];
        _heli setVariable ["RW_sb_anchor", _anchor];
        [[], [netId _anchor, netId _heli, _settings getOrDefault ["attachDistance", 6]]] remoteExec ["RW_fnc_sbSync", 0, true];
    },
    [_heli, _helper, _deadline]
] call CBA_fnc_waitUntilAndExecute;

[_heli] spawn {
    params ["_heli"];
    private _settings = _heli getVariable ["RW_sb_settings", createHashMap];
    private _break = _settings getOrDefault ["breakDistance", 60];
    private _detach = _settings getOrDefault ["detachDistance", 8];
    while {alive _heli && {_heli getVariable ["RW_sb_phase", ""] == "dropped"}} do {
        private _helper = _heli getVariable ["RW_sb_helper", objNull];
        private _pos = _heli getVariable ["RW_sb_anchorPos", []];
        if (!isNull _helper && {_pos isNotEqualTo []} && {_helper distance _pos > 0.3}) then {
            _helper setPosATL _pos;
            _helper setVelocity [0, 0, 0];
        };
        // Flying this far hoists whoever is already clipped in. It does not snap the rope and drop them.
        if (_pos isNotEqualTo [] && {_heli distance _pos >= _break}) then {
            [_heli] call RW_fnc_sbRaise;
        } else {
            if (_pos isNotEqualTo []) then {
                private _load = _heli getVariable ["RW_sb_load", []];
                private _keep = [];
                {
                    _x params ["_unit", "_harness", "_rope", "_bag"];
                    private _drop = isNull _unit || {!_bag && {!alive _unit}} || {_unit distance _pos > _detach};
                    if (_drop) then {
                        if (!isNull _rope) then { ropeDestroy _rope };
                        if (!isNull _harness) then {
                            detach _harness;
                            deleteVehicle _harness;
                        };
                        if (!isNull _unit) then {
                            _unit setVariable ["RW_sb_on", false, true];
                            if (isPlayer _unit && {alive _unit}) then {
                                ["Unhooked from the rope."] remoteExec ["hint", _unit];
                            };
                        };
                    } else {
                        _keep pushBack _x;
                    };
                } forEach _load;
                if (count _keep != count _load) then {
                    _heli setVariable ["RW_sb_load", _keep];
                    _heli setVariable ["RW_sb_attached", _keep apply { _x select 0 }, true];
                };
            };
        };
        sleep 0.5;
    };
};
