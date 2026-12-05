/*
    Spawns one Near Ambush line on the slots RW_fnc_naLine chose and sets the site waiting. Server only.

    The ambushers are created on their slots hidden and ordered prone, and shown 2 s later already flat, so nobody
    sees them drop. Only then are the early-contact handlers added, so nothing springs a line still settling:
      - Hit: any hit on an ambusher springs it.
      - FiredNear: a shot from anyone not on the ambusher side within about 69 m springs it. Intended: any nearby
        gunfire that is not their own counts as contact, whoever it was aimed at.
    The line holds fire with PATH off. LAMBS Danger is kept off the group until the post-spring release, because in
    COMBAT it issues its own stance and movement orders and would stand the line up.
    _line is [mode, centre, facing, slots]. _travelDir is the triggering player's direction of travel.
*/
params [["_site", createHashMap, [createHashMap]], ["_line", [], [[]]], ["_travelDir", 0, [0]]];

if (!isServer) exitWith {};

_line params ["_mode", "_center", "_faceDir", "_slots"];

private _id = _site get "id";
private _settings = _site get "settings";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "targetSide"));
private _classes = _settings get "unitClassnames";
private _autoRifles = _settings get "autoRifleClassnames";
private _autoSlot = [-1, floor random (count _slots)] select (_autoRifles isNotEqualTo []);

private _group = createGroup [_side, true];
_group setVariable ["RW_na_site", _site];
_group setVariable ["lambs_danger_disableGroupAI", true, true];

{
    private _class = if (_forEachIndex == _autoSlot) then { selectRandom _autoRifles } else { selectRandom _classes };
    private _unit = _group createUnit [_class, _x, [], 0, "CAN_COLLIDE"];
    _unit hideObjectGlobal true;
    _unit setPosATL _x;
    _unit setDir _faceDir;
    _unit setUnitPos "DOWN";
    _unit disableAI "PATH";
    _unit setVariable ["lambs_danger_disableAI", true, true];
    _unit setVariable ["gls_vice_no", true, true];    // a Glass Vices module must never light an ambusher
    if (_forEachIndex == _autoSlot) then { _group setVariable ["RW_na_autoRifle", _unit] };

    // Killed fires where the unit is local. Ambushers stay on the server, so the count is kept here.
    _unit setVariable ["RW_na_site", _site];
    _unit addEventHandler ["Killed", {
        params ["_unit"];
        private _site = _unit getVariable "RW_na_site";
        _site set ["kia", (_site get "kia") + 1];
        [_site, "loss", getPosATL _unit] call RW_fnc_recordContact;
        [_site] call RW_fnc_naReport;
    }];
} forEach _slots;

_group setBehaviour "COMBAT";
_group setCombatMode "GREEN";
_group setFormation "LINE";
_group allowFleeing 0;

_site set ["group", _group];
_site set ["mode", _mode];
_site set ["line", [_center, _faceDir, _slots, _travelDir]];
_site set ["status", "waiting"];
_site set ["spawnTime", time];
_site set ["spawnCount", (_site get "spawnCount") + 1];
_site set ["groupSize", count units _group];
[_site] call RW_fnc_naReport;

[units _group, _settings, format ["Near Ambush '%1'", _id]] call RW_fnc_intelDrop;
[_site, [_group], _settings, RW_fnc_naReport] call RW_fnc_trackContacts;

if (_settings get "debug") then {
    diag_log format ["RW Near Ambush '%1': %2 line of %3 at grid %4 facing %5.",
        _id, _mode, count units _group, [_center] call RW_fnc_posToGrid, round _faceDir];
};

[_group, _faceDir] spawn {
    params ["_group", "_faceDir"];

    sleep 2;
    if (isNull _group) exitWith {};

    {
        if (alive _x) then {
            _x setDir _faceDir;
            _x hideObjectGlobal false;

            _x addEventHandler ["Hit", {
                params ["_unit"];
                private _site = (group _unit) getVariable "RW_na_site";
                if (!isNil "_site") then { [_site, true] call RW_fnc_naSpring };
            }];

            _x addEventHandler ["FiredNear", {
                params ["_unit", "_firer"];
                if ((side group _firer) isEqualTo (side group _unit)) exitWith {};
                private _site = (group _unit) getVariable "RW_na_site";
                if (!isNil "_site") then { [_site, true] call RW_fnc_naSpring };
            }];
        };
    } forEach units _group;

    _group setVariable ["RW_na_placed", true];
};
