/*
    Records a planted or restored sensor. A restored sensor passes its imported id, plantedDate, plantedTime,
    plantedBy and plantedByUid so they carry over unchanged. A new plant gets a fresh id, the current mission date and
    time, and its planter from the GLS_sensorCreate requests fn_moduleSensorSystem.sqf noted: the player who stood
    within 3 m of the spot when Glass's Plant action asked for it. A sensor nothing asked for (Zeus, a script) is
    "zeus" with no uid. An object already recorded is left as it is. Server only.

    A new id is S<cycle>-<n>, or S<n> without a campaign cycle. The cycle makes it unique across sessions without
    the backend sending a counter back, so a recovered sensor's id is never given to another one.
*/
params [
    ["_sensor", objNull, [objNull]],
    ["_id", "", [""]],
    ["_date", "", [""]],
    ["_time", "", [""]],
    ["_by", "", [""]],
    ["_byUid", "", [""]]
];

if (!isServer || {isNull _sensor} || {isNil "RW_sn_tracked"}) exitWith {};
if (!isNil {_sensor getVariable "RW_sn_id"}) exitWith {};

private _new = _id isEqualTo "";
if (_new) then {
    private _cycle = missionNamespace getVariable ["RW_core_cycle", -1];
    private _taken = (RW_sn_tracked apply { _x getVariable ["RW_sn_id", ""] }) + (RW_sn_removed apply { _x select 0 });
    while { _id isEqualTo "" || {_id in _taken} } do {
        _id = if (_cycle isEqualType 0 && {_cycle >= 0}) then { format ["S%1-%2", _cycle, RW_sn_next] } else { format ["S%1", RW_sn_next] };
        RW_sn_next = RW_sn_next + 1;
    };

    // The request lands a frame or two before the object, 0.7 m in front of the planter. Old requests are dropped.
    RW_sn_requests = RW_sn_requests select { time - (_x select 0) < 30 };
    private _pos = getPosATL _sensor;
    private _match = RW_sn_requests findIf { ((_x select 1) distance2D _pos) < 1.5 };
    if (_match > -1) then {
        (RW_sn_requests deleteAt _match) params ["", "", "_name", "_uid"];
        _by = _name;
        _byUid = _uid;
    } else {
        _by = "zeus";
        _byUid = "";
    };
};

if (_date isEqualTo "" || {_time isEqualTo ""}) then {
    ([] call RW_fnc_snClock) params ["_nowDate", "_nowTime"];
    _date = _nowDate;
    _time = _nowTime;
};

_sensor setVariable ["RW_sn_id", _id];
_sensor setVariable ["RW_sn_type", getText (configOf _sensor >> "gls_sensor_item")];
_sensor setVariable ["RW_sn_date", _date];
_sensor setVariable ["RW_sn_time", _time];
_sensor setVariable ["RW_sn_by", _by];
_sensor setVariable ["RW_sn_byUid", _byUid];

// Destroyed in place: the dead object may stay, so it is listed as removed now.
_sensor addEventHandler ["Killed", {
    params ["_sensor", "_killer", "_instigator"];
    private _who = [_instigator, _killer] select (isNull _instigator);
    if (!isNull _who && {isPlayer _who}) then {
        [_sensor, "destroyed", name _who, getPlayerUID _who] call RW_fnc_snRemove;
    } else {
        [_sensor, "destroyed", "", ""] call RW_fnc_snRemove;
    };
}];

// Glass's recover action marks the sensor gls_sensor_taken just before it deletes it. Glass does not pass on who
// recovered it here, so it is the nearest player within 5 m: the ACE action works from 2.5 m and its progress bar
// keeps them there. Anything else that deletes it (Zeus, a script, cleanup) is unknown.
_sensor addEventHandler ["Deleted", {
    params ["_sensor"];
    if (_sensor getVariable ["gls_sensor_taken", false]) then {
        private _near = (allPlayers select { alive _x && {!(_x isKindOf "HeadlessClient_F")} && {_x distance _sensor < 5} })
            apply { [_x distance _sensor, _x] };
        _near sort true;
        if (_near isEqualTo []) then {
            [_sensor, "recovered", "", ""] call RW_fnc_snRemove;
        } else {
            private _who = (_near select 0) select 1;
            [_sensor, "recovered", name _who, getPlayerUID _who] call RW_fnc_snRemove;
        };
    } else {
        [_sensor, "unknown", "", ""] call RW_fnc_snRemove;
    };
}];

RW_sn_tracked pushBack _sensor;

if (RW_sn_debug) then {
    diag_log format ["RW Sensor System: recorded %1 %2 at %3, planted %4 %5 by %6%7.",
        _sensor getVariable "RW_sn_type", _id, (getPosATL _sensor) apply { round _x }, _date, _time, _by,
        [format [" (%1)", _byUid], ""] select (_byUid isEqualTo "")];
};
