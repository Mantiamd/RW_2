/*
    Opens ACE spectator with this terminal's limits. The players-only list is whoever is connected at this moment.

    Vision numbers are ACE's, not the original module's comment: -2 is normal, -1 is night vision, 0 to 7 are
    thermal. Sides are the side values ACE stores. The original passed 0 to 3, which never matched that list.

    The interface is not forced. ACE opens the pause menu on Esc when it is forced, and closes spectator when it
    is not. Esc still leaves, and the filters are put back by the ace_spectatorSet handler in RW_fnc_spSync.
*/
params [["_settings", [], [[]]]];

if (!hasInterface) exitWith {};
_settings params [
    "_id",
    "_netId",
    "_actionText",
    "_free",
    "_first",
    "_third",
    "_nvg",
    "_thermal",
    "_ownSide",
    "_playersOnly",
    "_debug"
];

// A second terminal must save the original filters, not the ones the first terminal already changed.
if (!isNil "RW_sp_saved") then {
    [false] call ace_spectator_fnc_setSpectator;
    call RW_fnc_spRestore;
};

RW_sp_saved = [
    +(missionNamespace getVariable ["ace_spectator_availableModes", [0, 1, 2]]),
    +(missionNamespace getVariable ["ace_spectator_availableVisions", [-2, -1, 0, 1]]),
    +(missionNamespace getVariable ["ace_spectator_availableSides", [west, east, independent, civilian]]),
    +(missionNamespace getVariable ["ace_spectator_unitWhitelist", []]),
    +(missionNamespace getVariable ["ace_spectator_unitBlacklist", []])
];

private _addCam = [];
private _removeCam = [];
{
    if (_x select 0) then { _addCam pushBack (_x select 1) } else { _removeCam pushBack (_x select 1) };
} forEach [[_free, 0], [_first, 1], [_third, 2]];
[_addCam, _removeCam] call ace_spectator_fnc_updateCameraModes;

private _addVision = [-2];
private _removeVision = [];
if (_nvg) then { _addVision pushBack -1 } else { _removeVision pushBack -1 };
if (_thermal) then {
    _addVision append [0, 1, 2, 3, 4, 5, 6, 7];
} else {
    _removeVision append [0, 1, 2, 3, 4, 5, 6, 7];
};
[_addVision, _removeVision] call ace_spectator_fnc_updateVisionModes;

private _sides = [east, west, independent, civilian];
// The group's side: a captive or unconscious player reads as civilian himself.
private _playerSide = side group player;
if (_ownSide && {_playerSide in _sides}) then {
    [[_playerSide], _sides - [_playerSide]] call ace_spectator_fnc_updateSides;
} else {
    [_sides, []] call ace_spectator_fnc_updateSides;
};

if (_playersOnly) then {
    private _players = allPlayers;
    [_players, allUnits - _players] call ace_spectator_fnc_updateUnits;
};

if (_debug) then {
    diag_log format ["RW ACE Spectator '%1': entering. Free %2, first %3, third %4, NVG %5, thermal %6, own side %7, players only %8.", _id, _free, _first, _third, _nvg, _thermal, _ownSide, _playersOnly];
};

// Hide stays at ACE's default, so the player is out of the way until they leave the terminal.
[true, false] call ace_spectator_fnc_setSpectator;

[{ !isNull (uiNamespace getVariable ["ace_spectator_display", displayNull]) }, {
    private _display = uiNamespace getVariable ["ace_spectator_display", displayNull];
    if (isNull _display) exitWith {};
    _display displayAddEventHandler ["KeyDown", {
        params ["", "_key"];
        if (_key != 1) exitWith { false };
        [false] call ace_spectator_fnc_setSpectator;
        true
    }];
}, [], 5] call CBA_fnc_waitUntilAndExecute;
