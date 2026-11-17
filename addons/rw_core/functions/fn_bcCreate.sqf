/*
    Disguises one module's men and gives each his own proximity trigger. Server only.
    Deviation: there is no bcReport and this does not start a spawn cycle. Bad Civi is a facility on men who
    already exist, not a spawned objective, and it does not write a campaign result. The ID is still claimed so
    it cannot collide with one that does. Sites that spawn their own bad civis call RW_fnc_bcSpawn instead.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};
if !([_id, "Bad Civi"] call RW_fnc_claimId) exitWith {};

_settings set ["id", _id];

private _units = [];
{
    if (_x getVariable ["RW_bc_ready", false]) then {
        [format ["Bad Civi '%1' left %2 alone because another module already disguises him.", _id, name _x]] call RW_fnc_warn;
    } else {
        _units pushBack _x;
    };
} forEach (_settings get "units");
if (_units isEqualTo []) exitWith {};

_settings set ["units", _units];
{ [_x, _settings] call RW_fnc_bcSetup } forEach _units;

if (_settings get "debug") then {
    diag_log format ["RW Bad Civi '%1': disguised %2 men, trigger side %3, unit side %4, %5 m, %6 pct.",
        _id, count _units, _settings get "triggerSide", _settings get "unitSide", _settings get "detectionDistance", _settings get "chance"];
};
