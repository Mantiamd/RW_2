/*
    Validates a Logistics Route stage list and returns it as a list of hashmaps, or nil after warning when the chain
    cannot run. Positions are not resolved here; RW_fnc_lrPlan does that, so this stays testable on any map.

    _data is the list (import file) or the same list as text (Eden paste field). Each stage is a list of
    [key, value] pairs with a "type":
      legs   boat, truck, carry: "from", "to" (text: edge, a marker name or an 8-digit grid) and "waypointGrids"
      points stash: "grid", "composition", "dir"; drop: "grid", "waitTime" (seconds, default _waitTime)

    Rules: the chain starts with a boat or truck leg from the map edge and ends with one to the map edge. Two points
    are never adjacent. Two adjacent legs hand over at the first one's "to" or the second one's "from". A boat starts
    only at the edge or a stash and ends only at the edge or a stash. At least one drop is required.

    Each returned stage has "type", "kind" (leg or point) and "number" (1-based, as written). A leg's "from" and "to"
    are "edge", the handoff text, or "" where the neighbouring point supplies the position.
*/
params ["_data", ["_label", "", [""]], ["_waitTime", 120, [0]]];

private _fnc_fail = {
    [format ["%1 %2, so it was skipped.", _label, _this]] call RW_fnc_warn;
    nil
};

if (isNil "_data") then { _data = [] };
if (_data isEqualType "") then {
    private _text = _data trim [" " + toString [9, 10, 13], 0];
    _data = if (_text isEqualTo "") then { [] } else { parseSimpleArray _text };
};
if (!(_data isEqualType []) || {_data isEqualTo []}) exitWith { "has no stages" call _fnc_fail };

private _legTypes = ["boat", "truck", "carry"];
private _pointTypes = ["stash", "drop"];

// Text values are trimmed, and "edge" is matched in any case so the import can write "Edge".
private _fnc_text = {
    params ["_entry", "_key", "_number"];
    private _value = _entry getOrDefault [_key, ""];
    if !(_value isEqualType "") then {
        [format ["%1 stage %2 setting '%3' must be text, so it is ignored.", _label, _number, _key]] call RW_fnc_warn;
        _value = "";
    };
    _value = _value trim [" ", 0];
    if (_value == "edge") then { _value = "edge" };
    _value
};

private _stages = [];
private _bad = "";
{
    private _number = _forEachIndex + 1;
    private _entry = if (_x isEqualType createHashMap) then { _x } else { [_x] call RW_fnc_pairsToHashMap };
    if (isNil "_entry") exitWith { _bad = format ["stage %1 is not a list of [key, value] pairs", _number] };

    private _type = _entry getOrDefault ["type", ""];
    if !(_type isEqualType "") then { _type = "" };
    _type = toLower (_type trim [" ", 0]);

    private _stage = createHashMapFromArray [["type", _type], ["number", _number]];
    if (_type in _legTypes) then {
        _stage set ["kind", "leg"];
        _stage set ["from", [_entry, "from", _number] call _fnc_text];
        _stage set ["to", [_entry, "to", _number] call _fnc_text];

        // Not lowercased like other lists: a marker name keeps its case for the warning text.
        private _waypoints = _entry getOrDefault ["waypointGrids", []];
        if (_waypoints isEqualType "") then { _waypoints = _waypoints splitString ("," + toString [10, 13]) };
        if (!(_waypoints isEqualType []) || {_waypoints findIf { !(_x isEqualType "") } != -1}) then {
            [format ["%1 stage %2 setting 'waypointGrids' must be a list of text, so it has no waypoints.", _label, _number]] call RW_fnc_warn;
            _waypoints = [];
        };
        _stage set ["waypointGrids", (_waypoints apply { _x trim [" ", 0] }) select { _x isNotEqualTo "" }];
    } else {
        if !(_type in _pointTypes) exitWith {
            _bad = format ["stage %1 type '%2' is not one of %3", _number, _type, _legTypes + _pointTypes];
        };
        _stage set ["kind", "point"];
        private _grid = [_entry, "grid", _number] call _fnc_text;
        if (_grid isEqualTo "" || {_grid == "edge"}) exitWith {
            _bad = format ["%1 stage %2 has no grid", _type, _number];
        };
        _stage set ["grid", _grid];
        if (_type == "drop") then {
            private _wait = _entry getOrDefault ["waitTime", _waitTime];
            if !(_wait isEqualType 0) then {
                [format ["%1 stage %2 setting 'waitTime' must be a number, so the default is used.", _label, _number]] call RW_fnc_warn;
                _wait = _waitTime;
            };
            _stage set ["waitTime", _wait max 0];
        } else {
            private _dir = _entry getOrDefault ["dir", 0];
            if !(_dir isEqualType 0) then { _dir = 0 };
            _stage set ["dir", _dir];
            _stage set ["composition", [_entry getOrDefault ["composition", []], format ["%1 stash %2", _label, _number]] call RW_fnc_parseComposition];
        };
    };
    if (_bad isNotEqualTo "") exitWith {};
    _stages pushBack _stage;
} forEach _data;
if (_bad isNotEqualTo "") exitWith { _bad call _fnc_fail };

private _count = count _stages;
private _first = _stages select 0;
private _last = _stages select (_count - 1);
if !((_first get "type") in ["boat", "truck"]) exitWith { "must start with a boat or truck stage" call _fnc_fail };
if !((_last get "type") in ["boat", "truck"]) exitWith { "must end with a boat or truck stage" call _fnc_fail };
if (_stages findIf { (_x get "type") == "drop" } == -1) exitWith { "has no drop stage" call _fnc_fail };

{
    if (_bad isNotEqualTo "") exitWith {};
    private _stage = _x;
    private _number = _stage get "number";
    private _prev = if (_forEachIndex > 0) then { _stages select (_forEachIndex - 1) } else { createHashMap };
    private _next = if (_forEachIndex < _count - 1) then { _stages select (_forEachIndex + 1) } else { createHashMap };
    private _prevKind = _prev getOrDefault ["kind", ""];
    private _nextKind = _next getOrDefault ["kind", ""];

    if ((_stage get "kind") == "point") then {
        if (_nextKind == "point") then { _bad = format ["stages %1 and %2 are both points", _number, _number + 1] };
        continue;
    };

    private _from = _stage get "from";
    private _to = _stage get "to";

    if (_forEachIndex == 0) then {
        if (_from isEqualTo "") then { _from = "edge" };
        if (_from != "edge") exitWith { _bad = "must start at edge" };
    } else {
        if (_from == "edge") exitWith { _bad = format ["stage %1 cannot start at edge, only the first stage can", _number] };
        if (_prevKind == "point" && {_from isNotEqualTo ""}) then {
            [format ["%1 stage %2 starts at the point before it, so its from is ignored.", _label, _number]] call RW_fnc_warn;
            _from = "";
        };
    };
    if (_bad isNotEqualTo "") exitWith {};

    if (_forEachIndex == _count - 1) then {
        if (_to isEqualTo "") then { _to = "edge" };
        if (_to != "edge") exitWith { _bad = "must end at edge" };
    } else {
        if (_to == "edge") exitWith { _bad = format ["stage %1 cannot end at edge, only the last stage can", _number] };
        if (_nextKind == "point" && {_to isNotEqualTo ""}) then {
            [format ["%1 stage %2 ends at the point after it, so its to is ignored.", _label, _number]] call RW_fnc_warn;
            _to = "";
        };
        // Two legs in a row hand over at one shared spot, written on either of them.
        if (_nextKind == "leg") then {
            private _nextFrom = _next get "from";
            if (_to isEqualTo "") then { _to = _nextFrom };
            if (_to isEqualTo "" || {_to == "edge"}) exitWith {
                _bad = format ["stages %1 and %2 need a handoff point: give stage %1 a to or stage %2 a from", _number, _number + 1];
            };
            if (_nextFrom isNotEqualTo "" && {_nextFrom != _to}) then {
                [format ["%1 stage %2 starts where stage %3 ends, so its from is ignored.", _label, _number + 1, _number]] call RW_fnc_warn;
            };
            _next set ["from", _to];
        };
    };
    if (_bad isNotEqualTo "") exitWith {};

    if ((_stage get "type") == "boat") then {
        if (_prevKind isNotEqualTo "" && {(_prev get "type") != "stash"}) exitWith {
            _bad = format ["boat stage %1 must start at edge or a stash", _number];
        };
        if (_nextKind isNotEqualTo "" && {(_next get "type") != "stash"}) exitWith {
            _bad = format ["boat stage %1 must end at edge or a stash", _number];
        };
    };
    if (_bad isNotEqualTo "") exitWith {};

    _stage set ["from", _from];
    _stage set ["to", _to];
} forEach _stages;
if (_bad isNotEqualTo "") exitWith { _bad call _fnc_fail };

_stages
