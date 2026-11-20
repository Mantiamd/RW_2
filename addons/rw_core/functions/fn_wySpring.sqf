/*
    Springs a waiting Waterway Ambush line. Acts once: RW_fnc_wyTick and every ambusher's Hit and FiredNear handler
    can call it, and only the first call does anything. Server only; safe unscheduled, because the sequence that
    sleeps runs in its own thread.

    The signal is a whistle by day, 1 s before the volley, or at night an illumination flare over the channel, 3 s
    before it. A trip flare at someone's feet will not sit on a boat, which is why the flare is a round in the air.
    With _contact (true for early contact from a hit or nearby shot) the line opens fire with the signal, so players
    who fired first get no free seconds.

    On the volley the line goes to fire at will and is told where the players within 300 m are, because the point of
    an ambush is that it does not wait to spot them. The B40 gunner stands so the rocket can clear the bank and is
    told to fire at the lead boat; he can miss, and nothing disables a boat by script. The automatic rifleman opens
    with an overhead burst (RW_fnc_naSuppress). After 60 s movement, stance and LAMBS are released so the survivors
    can fight on their own.
*/
params [["_site", createHashMap, [createHashMap]], ["_contact", false, [false]]];

if (!isServer) exitWith {};

private _group = _site get "group";
if (isNull _group || {_group getVariable ["RW_wy_sprung", false]}) exitWith {};
_group setVariable ["RW_wy_sprung", true];

private _alive = (units _group) select { alive _x };
if (_alive isEqualTo []) exitWith {};

private _settings = _site get "settings";
private _triggerSide = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
private _flareClass = _settings get "flareClassname";
private _center = (_site get "line") select 0;
private _isDay = sunOrMoon >= 0.5;

_site set ["status", "sprung"];
_site set ["springCause", ["entered", "contact"] select _contact];
_site set ["signal", ["whistle", "flare"] select (!_isDay && {_flareClass != ""})];
[_site] call RW_fnc_wyReport;

[_site, _group, _alive, _center, _contact, _triggerSide] spawn {
    params ["_site", "_group", "_alive", "_center", "_contact", "_triggerSide"];

    private _settings = _site get "settings";
    private _id = _site get "id";

    private _delay = 1;
    if ((_site get "signal") == "flare") then {
        private _water = _site get "pos";
        private _class = _settings get "flareClassname";
        if (isClass (configFile >> "CfgAmmo" >> _class)) then {
            private _flare = createVehicle [_class, _water, [], 0, "NONE"];
            if (!isNull _flare) then {
                _flare setPosATL [_water select 0, _water select 1, 80];
                _flare setVelocity [0, 0, -1];
            };
        } else {
            // A trip flare needs ground, and the line is already on the bank.
            private _mine = createMine [_class, _center, [], 0];
            _mine setDamage 1;
        };
        _delay = 3;
    } else {
        // playSound3D is heard on every machine, so the server plays it once.
        private _source = _alive select 0;
        private _whistle = selectRandom ["enemy_whistle_2", "enemy_whistle_3", "enemy_whistle_4", "enemy_whistling_2", "enemy_whistling_3", "enemy_whistling_4"];
        playSound3D [format ["\rw_core\sounds\reinforcements\%1.ogg", _whistle], _source, false, getPosASL _source, 5, 1, 300];
    };

    if (!_contact) then { sleep _delay };
    if (isNull _group) exitWith {};

    // A boat if one is in the kill zone, otherwise the nearest wading player.
    private _waterPlayers = [_triggerSide, "water"] call RW_fnc_wyPlayers;
    private _boats = _waterPlayers select { (vehicle _x) isKindOf "Ship" };
    private _target = objNull;
    if (_boats isNotEqualTo []) then {
        _boats = [_boats, [], { (vehicle _x) distance2D _center }, "ASCEND"] call BIS_fnc_sortBy;
        _target = vehicle (_boats select 0);
    } else {
        if (_waterPlayers isNotEqualTo []) then {
            _waterPlayers = [_waterPlayers, [], { _x distance2D _center }, "ASCEND"] call BIS_fnc_sortBy;
            _target = _waterPlayers select 0;
        };
    };

    _group setCombatMode "RED";
    _group setBehaviour "COMBAT";
    {
        if (alive _x) then { _x setUnitPos "MIDDLE" };
    } forEach units _group;
    [_group] call RW_fnc_aiReleaseWalk;

    {
        if (_x distance2D _center < 300) then { _group reveal [_x, 4] };
    } forEach ([_triggerSide, "ground"] call RW_fnc_wyPlayers);

    private _gunner = _group getVariable ["RW_wy_b40", objNull];
    if (alive _gunner && {!isNull _target}) then {
        _gunner setUnitPos "UP";
        private _launcher = secondaryWeapon _gunner;
        if (_launcher == "") then { _launcher = primaryWeapon _gunner };
        if (_launcher != "") then { _gunner selectWeapon _launcher };
        _gunner reveal [_target, 4];
        _gunner doTarget _target;
        _gunner doFire _target;
    };

    private _autoRifle = _group getVariable ["RW_wy_autoRifle", objNull];
    if (alive _autoRifle && {!isNull _target}) then {
        [_autoRifle, getPosATL _target, _triggerSide, ["", format ["Waterway Ambush '%1'", _id]] select (_settings get "debug")] spawn RW_fnc_naSuppress;
    };

    if (_settings get "debug") then {
        diag_log format ["RW Waterway Ambush '%1': sprung by %2 with a %3, %4 ambushers.",
            _id, _site get "springCause", _site get "signal", count (units _group select { alive _x })];
    };

    // The opening minute comes from the line, then the survivors are free to move and take cover.
    sleep 60;
    if (isNull _group) exitWith {};
    _group setVariable ["lambs_danger_disableGroupAI", nil, true];
    {
        if (alive _x) then {
            _x enableAI "PATH";
            _x setUnitPos "AUTO";
            _x setVariable ["lambs_danger_disableAI", nil, true];
        };
    } forEach units _group;
};
