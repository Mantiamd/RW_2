/*
    Works out what a civilian who knows something tells a player, from the live mission. Returns [topic, text, about]
    or [] when there is nothing to tell. Server only. It runs only when a player asks, never on a timer.

    "objective" reads the shared results table, the same data the export uses. A result is an objective when it has the
    shared objective fields (status, progress, grid, completedBy), so no list of objective types is needed, and it is
    still open while its status is pending, spawned or engaged. Only those within intelRange of the civilian count.
    "opfor" looks at the groups of the OPFOR side within intelRange. The nearest few are candidates, so he does not
    always point at the same patrol.
    Both give a direction, a distance rounded to intelPrecision and a grid square of that precision, never the exact
    grid. "about" is the objective ID, which only the export keeps; the player is told no ID.
    The resident's own topic is tried first and the other one is the fallback.
*/
params [["_unit", objNull, [objNull]], ["_resident", createHashMap, [createHashMap]], ["_village", createHashMap, [createHashMap]]];

private _settings = _village get "settings";
private _range = _settings get "intelRange";
private _precision = _settings get "intelPrecision";
private _here = getPosATL _unit;

private _fnc_objective = {
    // Types the players know by name. Anything else is "something", so a new objective type needs no change here.
    private _phrases = createHashMapFromArray [
        ["hvt", "an important man"],
        ["pow", "captured men"],
        ["destroy", "something the enemy guards"],
        ["poo", "something the enemy guards"],
        ["brightlight", "a downed airman"],
        ["sr71", "a crashed aircraft"],
        ["photograph", "something the enemy keeps out of sight"],
        ["soilsample", "something about the ground there"],
        ["wiretap", "an enemy telephone line"],
        ["camp", "an enemy camp"]
    ];

    private _candidates = [];
    {
        private _id = _x;
        private _row = [_y] call RW_fnc_pairsToHashMap;
        if (!isNil "_row" && {"completedBy" in _row} && {"progress" in _row} && {"status" in _row} && {"grid" in _row}) then {
            private _grid = _row get "grid";
            private _pos = if (_grid isEqualType "") then { [_grid] call RW_fnc_gridToPos } else { [] };
            if ((_row get "status") in ["pending", "spawned", "engaged"] && {_pos isNotEqualTo []} && {(_pos distance2D _here) <= _range}) then {
                _candidates pushBack [_id, toLower (_row getOrDefault ["type", ""]), _pos];
            };
        };
    } forEach (missionNamespace getVariable ["RW_core_results", createHashMap]);

    if (_candidates isEqualTo []) exitWith { [] };

    (selectRandom _candidates) params ["_id", "_type", "_pos"];
    ([_here, _pos, _precision] call RW_fnc_caDescribe) params ["_word", "_distance", "_grid"];
    [
        "objective",
        format ["I heard about %1, about %2 m to the %3 of here, around grid %4.", _phrases getOrDefault [_type, "something"], _distance, _word, _grid],
        _id
    ]
};

private _fnc_opfor = {
    private _opfor = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "opforSide"));

    // A disguised man is captive, so he is not counted as a soldier.
    private _fnc_soldiers = { (units _this) select { alive _x && {!captive _x} } };

    private _candidates = [];
    {
        private _soldiers = _x call _fnc_soldiers;
        if (_soldiers isNotEqualTo []) then {
            private _pos = getPosATL (_soldiers select 0);
            if ((_pos distance2D _here) <= _range) then { _candidates pushBack [_pos distance2D _here, _pos, _x] };
        };
    } forEach (allGroups select { (side _x) isEqualTo _opfor });

    if (_candidates isEqualTo []) exitWith { [] };

    _candidates sort true;
    (selectRandom (_candidates select [0, 3])) params ["_nearest", "_pos"];

    // Everyone within a short walk of the spot counts as the same sighting.
    private _count = 0;
    private _vehicles = false;
    {
        _x params ["_distance", "_otherPos", "_group"];
        if ((_otherPos distance2D _pos) <= 150) then {
            private _soldiers = _group call _fnc_soldiers;
            _count = _count + count _soldiers;
            if (_soldiers findIf { !isNull objectParent _x } != -1) then { _vehicles = true };
        };
    } forEach _candidates;

    private _size = if (_count <= 4) then { "a few men" } else { ["a patrol", "many men"] select (_count > 10) };
    ([_here, _pos, _precision] call RW_fnc_caDescribe) params ["_word", "_distance", "_grid"];
    [
        "opfor",
        format ["I saw %1%2 about %3 m to the %4 of here, near grid %5.", _size, ["", " with vehicles"] select _vehicles, _distance, _word, _grid],
        ""
    ]
};

private _topic = _resident get "topic";
private _order = [_topic, ["objective", "opfor"] select (_topic == "objective")];

private _answer = [];
{
    _answer = if (_x == "objective") then { call _fnc_objective } else { call _fnc_opfor };
    if (_answer isNotEqualTo []) exitWith {};
} forEach _order;

_answer
