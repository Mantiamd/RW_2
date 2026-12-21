/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: booby traps do not kill the side that owns them (RW_2
    e288f99). A mine has no side; RW_fnc_btMine now reveals each trap to every side but the trigger side, so their AI
    walk round it. Reported from the Co Chien campaign, mission 2: a VC Area Patrol lost two men to its own Booby
    Trap Area.
    1. Registers Booby Trap Area PB_Side (trigger side west, radius 60 m, 12 traps, no trip flares, trigger radius
       1500 m so the test player arms it) on dry ground 800-1100 m from the player, clear of RW_Test's hub base.
    2. Checks every trap is known to east, independent and civilian (mineDetectedBy) and not to west.
    3. Stands an east group of six 150 m west of the area with a waypoint 150 m east of it, so its path runs
       straight across the traps, and gives it up to 5 minutes. Checks it got across, nobody in it died or was
       knocked out, and no trap went off. Logs the group every 20 s.
    Logs "RWT PROBE ..." lines with PASS or FAIL, then a summary and "done".
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _fails = 0;
private _fnc_check = {
    params ["_ok", "_text"];
    if (!_ok) then { _fails = _fails + 1 };
    format ["%1: %2", ["FAIL", "PASS"] select _ok, _text] call _log;
};
private _handlers = missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap];

// 1. The trap area.
private _centre = [getPosATL player, 800, 1100, 10, 0, 0.2, 0] call BIS_fnc_findSafePos;
_centre set [2, 0];
[createHashMapFromArray [["type", "boobyTrapArea"], ["id", "PB_Side"], ["grid", [_centre] call RW_fnc_posToGrid],
    ["triggerSide", "west"], ["radius", 60], ["countMin", 12], ["countMax", 12], ["triggerRadius", 1500],
    ["tripFlare", false], ["debug", true]]] call (_handlers get "boobyTrapArea");
private _area = ((missionNamespace getVariable ["RW_bt_areas", []]) select { (_x get "id") isEqualTo "PB_Side" }) param [0, createHashMap];
private _t = time;
waitUntil { sleep 1; (_area getOrDefault ["status", ""]) isEqualTo "placed" || {time - _t > 30} };
private _positions = _area getOrDefault ["positions", []];
_centre = _area getOrDefault ["pos", _centre];
format ["PB_Side at %1: status %2, %3 trap(s)", [_centre] call RW_fnc_posToGrid, _area getOrDefault ["status", "<no area>"], count _positions] call _log;
if (_positions isEqualTo []) exitWith { "FAIL: no traps were placed" call _log; format ["summary: %1 fail(s)", _fails + 1] call _log; "done" call _log };

// 2. Who knows the traps.
private _mines = allMines select { (_x getVariable ["RW_bt", []]) isNotEqualTo [] && {(_x distance2D _centre) <= 80} };
format ["%1 RW trap mine(s) found near the area", count _mines] call _log;
[count _mines == count _positions, format ["every placed trap is a live mine (%1 of %2)", count _mines, count _positions]] call _fnc_check;
{
    private _side = _x;
    private _known = { _x mineDetectedBy _side } count _mines;
    [_known == count _mines, format ["%1 knows every trap (%2 of %3)", _side, _known, count _mines]] call _fnc_check;
} forEach [east, independent, civilian];
private _westKnows = { _x mineDetectedBy west } count _mines;
[_westKnows == 0, format ["west, the trigger side, knows none of them (%1 known)", _westKnows]] call _fnc_check;

// 3. An east group walks across.
private _start = _centre getPos [150, 270];
private _goal = _centre getPos [150, 90];
private _group = createGroup [east, true];
for "_i" from 1 to 6 do { _group createUnit ["O_Soldier_F", _start getPos [random 8, random 360], [], 0, "NONE"] };
_group setBehaviour "SAFE";
_group setFormation "COLUMN";
private _wp = _group addWaypoint [_goal, 0];
_group setCurrentWaypoint _wp;
private _units = units _group;
private _fnc_down = { { !alive _x || {_x getVariable ["ACE_isUnconscious", false]} } count _units };
private _detonated = { _area getOrDefault ["detonated", 0] };
_t = time;
while { time - _t < 300 && {((leader _group) distance2D _goal) > 40} && {(call _fnc_down) < count _units} } do {
    sleep 20;
    format ["east group at %1 s: leader %2 m from the area centre and %3 m from its goal; %4 down; %5 trap(s) went off",
        round (time - _t), round ((leader _group) distance2D _centre), round ((leader _group) distance2D _goal),
        call _fnc_down, call _detonated] call _log;
};
private _across = ((leader _group) distance2D _goal) <= 40 || {((leader _group) distance2D _start) > 250};
[_across, format ["the east group got across the trap area (leader %1 m from its goal after %2 s)", round ((leader _group) distance2D _goal), round (time - _t)]] call _fnc_check;
[(call _fnc_down) == 0, format ["no east soldier was killed or knocked out (%1 of %2 down)", call _fnc_down, count _units]] call _fnc_check;
[(call _detonated) == 0, format ["no trap went off (%1 detonated)", call _detonated]] call _fnc_check;
{ deleteVehicle _x } forEach _units;

format ["summary: %1 fail(s)", _fails] call _log;
"done" call _log;
