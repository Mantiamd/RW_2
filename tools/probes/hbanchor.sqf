/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: an instruction placed inside a Home Base's exclusion area is
    moved just outside it (stage 2 of the Home Base exclusion work, RW_fnc_hbMoveOut).
    For each of four RW_Test catalog instructions - Generic Objective L06_GO_Bunker, Camp L07_CP_Jungle, Kit Carson
    L13_KC_Informant and Area Patrol L01_AP_North - it registers a Home Base (exclusion radius 150 m) centred on the
    instruction's own grid, then starts the instruction through the real handler. Checks:
    - the "was inside Home Base ... moved N m outside it" warning names the instruction and no grid, and the new
      spot (RW_hb_moved) is outside the base (between 150 and 400 m from its centre);
    - where the result row has a grid, it is the new grid (the export shows the new spot);
    - the player is moved to each new spot for 40 s so trigger-spawned sites appear, and afterwards no living
      non-player unit stands inside any probe base.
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
private _radius = 150;
private _bases = [];
private _moved = [];

{
    private _id = _x;
    private _entry = [_id] call RWT_fnc_entry;
    private _instruction = [+(_entry get "instruction")] call RW_fnc_pairsToHashMap;
    private _grid = _instruction get "grid";
    private _centre = [_grid] call RW_fnc_gridToPos;
    private _baseId = format ["PB_Base_%1", _forEachIndex + 1];
    [createHashMapFromArray [["type", "homeBase"], ["id", _baseId], ["grid", _grid], ["exclusionRadius", _radius]]] call (_handlers get "homeBase");
    _bases pushBack _centre;

    private _before = count (missionNamespace getVariable ["RW_core_warnings", []]);
    [_instruction] call (_handlers get (_instruction get "type"));
    private _new = ((missionNamespace getVariable ["RW_core_warnings", []]) select [_before]) select { (format ["'%1'", _id]) in (_x select 1) && {"was inside Home Base" in (_x select 1)} };
    private _moves = (missionNamespace getVariable ["RW_hb_moved", createHashMap]) toArray false;
    private _move = _moves select { (format ["'%1'", _id]) in (_x select 0) };
    if (_new isEqualTo [] || {_move isEqualTo []}) then {
        [false, format ["%1 (%2): no 'was inside Home Base' warning or move record", _id, _instruction get "type"]] call _fnc_check;
    } else {
        private _text = (_new select 0) select 1;
        [!("grid" in _text), format ["%1 chat warning names no grid: %2", _id, _text]] call _fnc_check;
        private _newPos = ((_move select 0) select 1) select 1;
        private _newGrid = [_newPos] call RW_fnc_posToGrid;
        private _distance = round (_newPos distance2D _centre);
        [_distance > _radius && {_distance < _radius + 250}, format ["%1 moved to %2, %3 m from the base centre (outside %4 m)", _id, _newGrid, _distance, _radius]] call _fnc_check;
        private _row = (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault [_id, []];
        private _rowGrid = if (_row isEqualType []) then { (_row select { _x isEqualType [] && {count _x == 2} && {(_x select 0) isEqualTo "grid"} }) apply { _x select 1 } } else { [] };
        if (_rowGrid isNotEqualTo []) then {
            [(_rowGrid select 0) isEqualTo _newGrid, format ["%1 result grid %2 is the new grid", _id, _rowGrid select 0]] call _fnc_check;
        } else {
            format ["%1: result row has no grid (%2)", _id, _row] call _log;
        };
        if (_newPos isNotEqualTo []) then { _moved pushBack [_id, _newPos] };
    };
} forEach ["L06_GO_Bunker", "L07_CP_Jungle", "L13_KC_Informant", "L01_AP_North"];

// Walk the player past each new spot so trigger-spawned sites appear, then look inside the bases.
{
    _x params ["_id", "_spot"];
    RWT_tp setPosATL (_spot getPos [40, random 360]);
    sleep 40;
    format ["visited %1 at %2", _id, [_spot] call RW_fnc_posToGrid] call _log;
} forEach _moved;

private _inside = allUnits select {
    private _u = _x;
    alive _u && {!isPlayer _u} && {_bases findIf { (_u distance2D _x) <= _radius } >= 0}
};
[_inside isEqualTo [], format ["no non-player unit inside a probe base (%1 found: %2)", count _inside, _inside apply { [typeOf _x, [getPosATL _x] call RW_fnc_posToGrid] }]] call _fnc_check;

format ["summary: %1 fail(s)", _fails] call _log;
"done" call _log;
