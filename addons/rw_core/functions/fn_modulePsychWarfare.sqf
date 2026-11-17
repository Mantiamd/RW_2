/*
    Server-side init for the Psych Warfare module. One per mission. Settings come from the import file's
    psychWarfare section when it exists, otherwise from Eden.

    Deviation: this is a settings-only system. It does not take an instruction and it does not spawn. The
    planted count is campaign state, so the import can send the last exported count back in that section.
    The count is named planted because items is the card classname list. Debug only writes the RPT, because
    there is no site to mark.

    Players leave a death card on a dead soldier of the target side, outside every Home Base. One card per
    body. Courage and commanding fall once the count reaches the threshold, down to a floor. Aim is unchanged.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_py_active", false]) exitWith {
    ["Multiple Psych Warfare modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_py_active = true;

// When the import file has a section it replaces the Eden values entirely, as Smarter AA does.
private _import = ["psychWarfare"] call RW_fnc_getSettings;
private _settings = [[_logic, _import] select (count _import > 0)] call RW_fnc_pyParseSettings;
if (isNil "_settings") exitWith { true };

if !(["psychWarfare", "Psych Warfare"] call RW_fnc_claimId) exitWith { true };

RW_py_settings = _settings;
publicVariable "RW_py_settings";
[] call RW_fnc_pyRefresh;

// The public variable handler does not fire on the machine that sent it.
{ [_x] call RW_fnc_pyTag } forEach allUnits;

if (_settings get "debug") then {
    diag_log format ["RW Psych Warfare: on. Side %1, %2 cards planted, threshold %3, floor %4 percent, %5 card classes.",
        _settings get "side", _settings get "planted", _settings get "minThreshold", _settings get "floorPercent", count (_settings get "items")];
};

true
