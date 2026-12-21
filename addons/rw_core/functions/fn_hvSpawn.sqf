/*
    Spawns one HVT objective site: its composition and defenders, and on the real site (_isHvtSite) the HVT itself.
    When an earlier cycle captured or killed the HVT, the site spawns bare.
    Returns grpNull, because the objective spawns once. Server only; called by RW_fnc_spawnScheduler.

    Deviation: the objective fails in the HVT's state handler below, because RW_2 has no shared fail helper.
*/
params [
    ["_objective", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_pos", [], [[]]],
    ["_dir", 0, [0]],
    ["_entries", [], [[]]],
    ["_isHvtSite", false, [false]]
];

if (!isServer) exitWith { grpNull };

private _id = _objective get "id";
private _over = (_objective get "status") in ["captured", "failed"];

// Trap classnames in the composition arm only on a live dry hole. The real site and a finished site spawn the huts without them.
_entries = [_entries, _pos, _dir, _objective, format ["HVT '%1'", _id], !_isHvtSite && {!_over}, _settings get "triggerSide"] call RW_fnc_btComposition;
private _objects = [_entries, _pos, _dir, _settings] call RW_fnc_objectiveSite;

private _groups = [];
if (!_over) then {
    if ((_objective get "status") == "pending") then { _objective set ["status", "spawned"] };
    _groups = [_objective, _settings, _pos] call RW_fnc_objectiveGarrison;
    private _roving = [_objective, _settings, _pos, _objects] call RW_fnc_objectiveRove;
    if (!isNull _roving) then { _groups pushBack _roving };
    // Decoys smell the same as the real site, so smell alone can't tell them apart.
    [_pos, _settings, _objective] call RW_fnc_objectiveSmell;

    // Bad civis take building positions first, on the real site and on every decoy. The HVT uses what is left.
    private _positions = [];
    { _positions append (_x buildingPos -1) } forEach _objects;
    if (_settings get "badCivis") then { _positions = _positions call BIS_fnc_arrayShuffle };
    private _badSide = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "defenderSide"));
    [_positions, _pos, _settings, _badSide, _objective, _objective get "report", false, format ["HVT '%1'", _id]] call RW_fnc_bcSpawn;
    [_objective, _settings, _pos, format ["HVT '%1'", _id]] call RW_fnc_btObjective;

    if (_isHvtSite) then {

        // Progress is staged: 0 of 2 while free, 1 of 2 while restrained, 2 of 2 once extracted.
        private _onChange = {
            params ["_objective", "_hvt"];
            private _state = _hvt get "state";
            _objective set ["hvtState", _state];
            switch (_state) do {
                case "extracted": { [_objective, _hvt get "extractedBy"] call RW_fnc_objectiveComplete };
                case "dead": {
                    _objective set ["status", "failed"];
                    _objective set ["killedBy", _hvt get "killedBy"];
                    [_objective] call RW_fnc_hvReport;
                };
                default {
                    _objective set ["progress", [[0, 2], [1, 2]] select (_state == "restrained")];
                    [_objective] call RW_fnc_hvReport;
                };
            };
        };

        private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "hvtSide"));
        [_objective, +(_settings get "hvt"), _side, _positions, _pos, false, _settings, _onChange] call RW_fnc_objectiveCaptive;
        _objective set ["hvtState", "free"];
    };
};

[_objective] call RW_fnc_hvReport;

if (_settings get "debug") then {
    private _unitCount = 0;
    { _unitCount = _unitCount + count units _x } forEach _groups;
    diag_log format ["RW HVT '%1': spawned %2 site with %3 objects at grid %4, %5 defender groups with %6 units.",
        _id, ["decoy", "real"] select _isHvtSite, count _objects, [_pos] call RW_fnc_posToGrid, count _groups, _unitCount];
};

grpNull
