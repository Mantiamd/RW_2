/*
    Test player's machine: plants a MINISID, a relay MINISID and a second MINISID near _pos, for the sensor directive
    in fn_importRun.sqf. Each one sends the same GLS_sensorCreate server event Glass's "Plant" ACE action sends when
    its progress bar ends (gls_fnc_sensorPlace), so the server creates it as a player's plant and RW Sensor System
    records it, crediting the player within 3 m as the planter. The player steps to each spot and the sensor goes
    0.7 m in front of them, as Glass does. The progress bar and the inventory item are skipped: the server side does
    not read either. Runs where the player is local (remoteExec from the server on a dedicated server, a direct
    call in single player). Logs each plant on the server with "RWT SENSOR ..." lines.
*/
params ["_pos"];

private _fnc_report = {
    params ["_line"];
    if (isServer) then { diag_log text ("RWT SENSOR " + _line) } else { [("RWT SENSOR " + _line)] remoteExec ["RWT_fnc_logServer", 2] };
};

if (!hasInterface || {isNull player}) exitWith { "no local player to plant with" call _fnc_report };
if (isNil "CBA_fnc_serverEvent" || {!isClass (configFile >> "CfgWeapons" >> "gls_sensor_minisid")}) exitWith {
    "the Glass sensors are not loaded" call _fnc_report;
};

private _dir = getDir player;
{
    _x params ["_item", "_offset"];
    private _stand = _pos getPos [_offset, _dir + 90];
    _stand set [2, 0];
    player setPosATL _stand;
    player setDir _dir;
    sleep 0.5;
    private _spot = _stand getPos [0.7, _dir];
    _spot set [2, 0];
    ["GLS_sensorCreate", [_item, _spot, _dir]] call CBA_fnc_serverEvent;
    format ["%1 sent at %2", _item, _spot apply { round _x }] call _fnc_report;
    sleep 1;
} forEach [
    ["gls_sensor_minisid", 0],
    ["gls_sensor_relay", 3],
    ["gls_sensor_minisid", 6]
];
