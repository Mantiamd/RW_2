/*
    Spawns one POW objective site: its composition and defenders, and on the real site (_isPowSite) every prisoner
    still held, handcuffed at the site's building positions. When an earlier cycle rescued or failed the objective,
    the site spawns bare. Returns grpNull, because the objective spawns once. Server only; called by
    RW_fnc_spawnScheduler.

    The objective is rescued once no prisoner is held any more and at least one was extracted, and fails when every
    prisoner died. Deviation: the objective fails in the prisoners' state handler below, because RW_2 has no shared
    fail helper.
*/
params [
    ["_objective", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_pos", [], [[]]],
    ["_dir", 0, [0]],
    ["_entries", [], [[]]],
    ["_isPowSite", false, [false]]
];

if (!isServer) exitWith { grpNull };

private _id = _objective get "id";
private _over = (_objective get "status") in ["rescued", "failed"];

// Trap classnames in the composition arm only on a live dry hole. The real site and a finished site spawn the huts without them.
_entries = [_entries, _pos, _dir, _objective, format ["POW '%1'", _id], !_isPowSite && {!_over}, _settings get "triggerSide"] call RW_fnc_btComposition;
private _objects = [_entries, _pos, _dir, _settings] call RW_fnc_objectiveSite;

private _groups = [];
if (!_over) then {
    if ((_objective get "status") == "pending") then { _objective set ["status", "spawned"] };
    _groups = [_objective, _settings, _pos] call RW_fnc_objectiveGarrison;
    private _roving = [_objective, _settings, _pos, _objects] call RW_fnc_objectiveRove;
    if (!isNull _roving) then { _groups pushBack _roving };
    // Decoys smell the same as the real site, so smell alone can't tell them apart.
    [_pos, _settings, _objective] call RW_fnc_objectiveSmell;

    // Prisoners take the composition's building positions first. Bad civis, on the real site and on every decoy,
    // use what is left.
    private _positions = [];
    { _positions append (_x buildingPos -1) } forEach _objects;
    if (_settings get "badCivis") then { _positions = _positions call BIS_fnc_arrayShuffle };

    if (_isPowSite) then {

        private _onChange = {
            params ["_objective", "_prisoner"];
            private _prisoners = _objective get "prisoners";
            private _extracted = _prisoners select { (_x get "state") == "extracted" };
            _objective set ["progress", [count _extracted, count _prisoners]];

            // A prisoner released from their cuffs on site is still held: they can't leave without players.
            if ((_prisoners findIf { (_x get "state") in ["free", "restrained"] }) != -1) exitWith {
                [_objective] call RW_fnc_pwReport;
            };

            if (_extracted isEqualTo []) exitWith {
                _objective set ["status", "failed"];
                [_objective] call RW_fnc_pwReport;
            };

            // Credited to whoever brought out the last prisoner, as the one who finished the rescue.
            private _by = _prisoner get "extractedBy";
            if (_by isEqualTo "") then { _by = (_extracted select -1) get "extractedBy" };
            [_objective, _by, true] call RW_fnc_objectiveComplete;
        };

        private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "prisonerSide"));
        {
            if ((_x get "state") == "restrained") then {
                [_objective, _x, _side, _positions, _pos, true, _settings, _onChange] call RW_fnc_objectiveCaptive;
                // The shared captive keeps vest, pack and assigned items for the HVT. A prisoner keeps only the uniform.
                private _unit = _x get "unit";
                if (!isNull _unit) then {
                    removeHeadgear _unit;
                    removeGoggles _unit;
                    removeVest _unit;
                    removeBackpack _unit;
                    removeAllAssignedItems _unit;
                };
            };
        } forEach (_objective get "prisoners");
    };

    private _badSide = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "defenderSide"));
    [_positions, _pos, _settings, _badSide, _objective, _objective get "report", false, format ["POW '%1'", _id]] call RW_fnc_bcSpawn;
    [_objective, _settings, _pos, format ["POW '%1'", _id]] call RW_fnc_btObjective;
};

[_objective] call RW_fnc_pwReport;

if (_settings get "debug") then {
    private _unitCount = 0;
    { _unitCount = _unitCount + count units _x } forEach _groups;
    diag_log format ["RW POW '%1': spawned %2 site with %3 objects at grid %4, %5 defender groups with %6 units.",
        _id, ["decoy", "real"] select _isPowSite, count _objects, [_pos] call RW_fnc_posToGrid, count _groups, _unitCount];
};

grpNull
