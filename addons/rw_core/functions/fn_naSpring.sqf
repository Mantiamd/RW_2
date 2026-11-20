/*
    Springs a waiting Near Ambush line. Acts once: RW_fnc_naTick and every ambusher's Hit and FiredNear handler can
    call it, and only the first call does anything. Server only; safe unscheduled, because the sequence that sleeps
    runs in its own thread.

    The signal is a whistle by day, 1 s before the volley, or at night a trip flare set off at the feet of the
    ambushed group's leader, 3 s before it. With _contact (true for early contact from a hit or nearby shot) the
    line opens fire with the signal, so players who fired first get no free seconds.
    On the volley the line goes to fire at will, crouched, and is told where the players within 300 m are, because
    the point of an ambush is that it does not wait to spot them. The automatic rifleman opens with an overhead burst
    (RW_fnc_naSuppress). After 60 s movement, stance and LAMBS are released so the survivors can fight on their own.
*/
params [["_site", createHashMap, [createHashMap]], ["_contact", false, [false]]];

if (!isServer) exitWith {};

private _group = _site get "group";
if (isNull _group || {_group getVariable ["RW_na_sprung", false]}) exitWith {};
_group setVariable ["RW_na_sprung", true];

private _alive = (units _group) select { alive _x };
if (_alive isEqualTo []) exitWith {};

private _settings = _site get "settings";
private _triggerSide = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
private _flareClass = _settings get "tripFlareClassname";
private _center = (_site get "line") select 0;
private _isDay = sunOrMoon >= 0.5;

_site set ["status", "sprung"];
_site set ["springCause", ["walkIn", "contact"] select _contact];
_site set ["signal", ["whistle", "flare"] select (!_isDay && {_flareClass != ""})];
[_site] call RW_fnc_naReport;

[_site, _group, _alive, _center, _contact, _triggerSide] spawn {
    params ["_site", "_group", "_alive", "_center", "_contact", "_triggerSide"];

    private _settings = _site get "settings";
    private _id = _site get "id";

    // The leader of the nearest player's group, or that player when his leader is not with him on foot.
    private _players = [_triggerSide] call RW_fnc_naPlayers;
    private _anchor = objNull;
    if (_players isNotEqualTo []) then {
        _players = [_players, [], { _x distance2D _center }, "ASCEND"] call BIS_fnc_sortBy;
        _anchor = _players select 0;
        private _leader = leader group _anchor;
        if (_leader in _players) then { _anchor = _leader };
    };

    private _delay = 1;
    if ((_site get "signal") == "flare") then {
        private _mine = createMine [_settings get "tripFlareClassname", [getPosATL _anchor, _center] select (isNull _anchor), [], 0];
        _mine setDamage 1;
        _delay = 3;
    } else {
        // playSound3D is heard on every machine, so the server plays it once.
        private _source = _alive select 0;
        private _whistle = selectRandom ["enemy_whistle_2", "enemy_whistle_3", "enemy_whistle_4", "enemy_whistling_2", "enemy_whistling_3", "enemy_whistling_4"];
        playSound3D [format ["\rw_core\sounds\reinforcements\%1.ogg", _whistle], _source, false, getPosASL _source, 5, 1, 300];
    };

    if (!_contact) then { sleep _delay };
    if (isNull _group) exitWith {};

    _group setCombatMode "RED";
    _group setBehaviour "COMBAT";
    {
        if (alive _x) then { _x setUnitPos "MIDDLE" };
    } forEach units _group;
    [_group] call RW_fnc_aiReleaseWalk;

    {
        if (_x distance2D _center < 300) then { _group reveal [_x, 4] };
    } forEach ([_triggerSide] call RW_fnc_naPlayers);

    private _autoRifle = _group getVariable ["RW_na_autoRifle", objNull];
    if (alive _autoRifle && {!isNull _anchor}) then {
        [_autoRifle, getPosATL _anchor, _triggerSide, ["", format ["Near Ambush '%1'", _id]] select (_settings get "debug")] spawn RW_fnc_naSuppress;
    };

    if (_settings get "debug") then {
        diag_log format ["RW Near Ambush '%1': sprung by %2 with a %3, %4 ambushers.",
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
