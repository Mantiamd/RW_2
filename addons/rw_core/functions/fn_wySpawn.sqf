/*
    Spawns the Waterway Ambush line planned in RW_fnc_wyCreate and sets the site waiting. Server only.

    The ambushers are created on their slots hidden and crouched, and shown 2 s later still kneeling, so nobody
    sees them stand up. Only then are the early-contact handlers added, so nothing springs a line still settling:
      - Hit: any hit on an ambusher springs it.
      - FiredNear: a shot from anyone not on the ambusher side within about 69 m springs it. Intended: any nearby
        gunfire that is not their own counts as contact, whoever it was aimed at.
    The line holds fire with PATH off. LAMBS Danger is kept off the group until the post-spring release, because in
    COMBAT it issues its own stance and movement orders and would stand the line up.
    _travelDir is only for the log. The line was placed at Create, so the boat's direction does not move it.
*/
params [["_site", createHashMap, [createHashMap]], ["_travelDir", 0, [0]]];

if (!isServer) exitWith {};

(_site get "line") params ["_center", "_faceDir", "_slots"];

private _id = _site get "id";
private _settings = _site get "settings";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "targetSide"));
private _classes = _settings get "unitClassnames";
private _autoRifles = _settings get "autoRifleClassnames";
private _b40Class = _settings get "b40Classname";
private _b40Slot = _site get "b40Slot";
private _autoSlot = _site get "autoSlot";

private _group = createGroup [_side, true];
_group setVariable ["RW_wy_site", _site];
_group setVariable ["lambs_danger_disableGroupAI", true, true];

{
    private _class = selectRandom _classes;
    if (_forEachIndex == _b40Slot && {_b40Class != ""}) then { _class = _b40Class };
    if (_forEachIndex == _autoSlot && {_autoRifles isNotEqualTo []}) then { _class = selectRandom _autoRifles };

    private _unit = _group createUnit [_class, _x, [], 0, "CAN_COLLIDE"];
    _unit hideObjectGlobal true;
    _unit setPosATL _x;
    _unit setDir _faceDir;
    _unit setUnitPos "MIDDLE";
    _unit disableAI "PATH";
    _unit setVariable ["lambs_danger_disableAI", true, true];
    _unit setVariable ["gls_vice_no", true, true];    // a Glass Vices module must never light an ambusher
    if (_forEachIndex == _b40Slot) then { _group setVariable ["RW_wy_b40", _unit] };
    if (_forEachIndex == _autoSlot) then { _group setVariable ["RW_wy_autoRifle", _unit] };

    // Killed fires where the unit is local. Ambushers stay on the server, so the count is kept here.
    _unit setVariable ["RW_wy_site", _site];
    _unit addEventHandler ["Killed", {
        params ["_unit"];
        private _site = _unit getVariable "RW_wy_site";
        _site set ["kia", (_site get "kia") + 1];
        [_site, "loss", getPosATL _unit] call RW_fnc_recordContact;
        [_site] call RW_fnc_wyReport;
    }];
} forEach _slots;

_group setBehaviour "COMBAT";
_group setCombatMode "GREEN";
_group setFormation "LINE";
_group allowFleeing 0;

_site set ["group", _group];
_site set ["status", "waiting"];
_site set ["spawnTime", time];
_site set ["spawnCount", (_site get "spawnCount") + 1];
_site set ["groupSize", count units _group];
[_site] call RW_fnc_wyReport;

[units _group, _settings, format ["Waterway Ambush '%1'", _id]] call RW_fnc_intelDrop;
[_site, [_group], _settings, RW_fnc_wyReport] call RW_fnc_trackContacts;

if (_settings get "debug") then {
    diag_log format ["RW Waterway Ambush '%1': bank line of %2 at grid %3 facing %4, triggered heading %5.",
        _id, count units _group, [_center] call RW_fnc_posToGrid, round _faceDir, round _travelDir];
};

[_group, _faceDir] spawn {
    params ["_group", "_faceDir"];

    sleep 2;
    if (isNull _group) exitWith {};

    {
        if (alive _x) then {
            _x setDir _faceDir;
            _x setUnitPos "MIDDLE";
            _x hideObjectGlobal false;

            _x addEventHandler ["Hit", {
                params ["_unit"];
                private _site = (group _unit) getVariable "RW_wy_site";
                if (!isNil "_site") then { [_site, true] call RW_fnc_wySpring };
            }];

            _x addEventHandler ["FiredNear", {
                params ["_unit", "_firer"];
                if ((side group _firer) isEqualTo (side group _unit)) exitWith {};
                private _site = (group _unit) getVariable "RW_wy_site";
                if (!isNil "_site") then { [_site, true] call RW_fnc_wySpring };
            }];
        };
    } forEach units _group;

    _group setVariable ["RW_wy_placed", true];
};
