/*
    Registers one Home Base and its intel turn-in, then reports the base once. Players turn intel in with an ACE
    self-action anywhere inside the exclusion radius (RW_fnc_hbTurnIn), and on an attached object when there is one.
    Server only.

    Deviation: there is no hbSpawn. A base is a placed facility. Its homeBase row tells the backend where the base
    is and how far it reaches. The intel turn-in shares this ID, so RW_fnc_itAttach is given the base and its
    turn-ins are written into the same homeBase row through RW_fnc_hbReport.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};
if !([_id, "Home Base"] call RW_fnc_claimId) exitWith {};

if (isNil "RW_hb_areas") then { RW_hb_areas = [] };
// [id, position, turn-in radius, exclusion radius, height]
RW_hb_areas pushBack [
    _id,
    _pos,
    _settings get "turnInRadius",
    _settings get "exclusionRadius",
    _settings get "height"
];

// The first base starts the prisoner watch, which checks every base's exclusion cylinder.
if (isNil "RW_pr_rows" && {["prisoners", "Prisoners"] call RW_fnc_claimId}) then {
    RW_pr_rows = [];
    [{ call RW_fnc_prTick }, 2] call CBA_fnc_addPerFrameHandler;
};

// The first base also starts the watchdog that sends RW units back out of every base (RW_fnc_hbWatch).
if (isNil "RW_hb_watchHandler") then {
    RW_hb_watchHandler = [{ call RW_fnc_hbWatch }, 10] call CBA_fnc_addPerFrameHandler;
};

// ACE Field Rations pause inside the exclusion cylinder (RW_fnc_hbRations on every client, late joiners included).
if (isNil "RW_hb_rationAreas") then { RW_hb_rationAreas = [] };
if (_settings get "disableRations") then {
    RW_hb_rationAreas pushBack [_pos, _settings get "exclusionRadius", _settings get "height"];
    [+ RW_hb_rationAreas] remoteExec ["RW_fnc_hbRations", 0, "RW_hb_rations"];
};

// Shared with Tracker. A Home Base has a ceiling; a Tracker's own grids pass -1 and have none.
if (isNil "RW_tracker_quietZones") then { RW_tracker_quietZones = [] };
RW_tracker_quietZones pushBack [_pos, _settings get "exclusionRadius", _settings get "height"];

// The import gives the object's name. An Eden module syncs objects instead, so the first one's variable name is
// reported, which is empty when it has none. Either way the backend can send it back as referenceObject.
private _objects = _settings get "objects";
private _reference = _settings get "referenceObject";
if (_reference isEqualTo "" && {_objects isNotEqualTo []}) then { _reference = vehicleVarName (_objects select 0) };

private _base = createHashMapFromArray [
    ["id", _id],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["turnInRadius", _settings get "turnInRadius"],
    ["exclusionRadius", _settings get "exclusionRadius"],
    ["height", _settings get "height"],
    ["disableRations", _settings get "disableRations"],
    ["referenceObject", _reference]
];

// itAttach reports the base along with its turn-in. RW_fnc_itTurnIn finds the turn-in by the base's ID when a player
// uses the self-action, because there may be no object. The self-action covers the exclusion area; HVTs and prisoners
// still have to be inside the turn-in radius. When the turn-in radius is the larger one (an exclusion radius of 0 keeps
// nothing out), the self-action covers that instead.
if (isNil "RW_hb_turnInPoints") then { RW_hb_turnInPoints = createHashMap };
RW_hb_turnInPoints set [_id, [_id, _pos, _objects, _settings get "debug", _base] call RW_fnc_itAttach];
if (isNil "RW_hb_turnInZones") then { RW_hb_turnInZones = [] };
// [id, position, radius, height]
RW_hb_turnInZones pushBack [_id, _pos, (_settings get "exclusionRadius") max (_settings get "turnInRadius"), _settings get "height"];
[+ RW_hb_turnInZones] remoteExec ["RW_fnc_hbTurnIn", 0, "RW_hb_turnIn"];

if (_settings get "debug") then {
    diag_log format ["RW Home Base '%1': grid %2, turn-in %3 m, exclusion %4 m, height %5 m, %6 intel objects, rations paused %7.",
        _id, [_pos] call RW_fnc_posToGrid, _settings get "turnInRadius", _settings get "exclusionRadius",
        _settings get "height", count _objects, _settings get "disableRations"];
    private _markers = [
        ["icon", _pos, "mil_flag", "ColorGreen", format ["Home Base %1", _id]],
        ["circle", _pos, _settings get "turnInRadius", "ColorGreen"],
        ["circle", _pos, _settings get "exclusionRadius", "ColorGrey"]
    ];
    { _markers pushBack ["icon", getPosATL _x, "mil_pickup", "ColorGreen", format ["Intel %1", _id]] } forEach _objects;
    [_id, _markers] call RW_fnc_dbDraw;
};
