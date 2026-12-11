/*
    Takes one entry off RW_rm_tracked and lists it as removed this session, with how ("recovered" when it was
    brought into a Home Base's exclusion cylinder, "gone" when it no longer exists), the base ("" when none) and
    the mission date and time. A recovered body or bag stays in the world, no longer tracked, even if it is
    carried out again. Server only.

    RW_rm_removed rows are [id, row pairs], so the report can sort them and new ids skip them.
*/
params [["_entry", createHashMap, [createHashMap]], ["_how", "gone", [""]], ["_base", "", [""]]];

if (!isServer || {isNil "RW_rm_removed"}) exitWith {};

private _id = _entry get "id";
private _index = RW_rm_tracked findIf { (_x get "id") isEqualTo _id };
if (_index < 0) exitWith {};
RW_rm_tracked deleteAt _index;

([] call RW_fnc_snClock) params ["_date", "_time"];

RW_rm_removed pushBack [_id, ([_entry] call RW_fnc_rmRow) + [
    ["how", _how],
    ["base", _base],
    ["date", _date],
    ["time", _time]
]];

if (RW_rm_debug) then {
    diag_log format ["RW Remains: %1 (%2) %3%4 at %5.", _id, _entry get "kind", _how,
        [format [" into Home Base '%1'", _base], ""] select (_base isEqualTo ""), (_entry get "pos") apply { round _x }];
};
