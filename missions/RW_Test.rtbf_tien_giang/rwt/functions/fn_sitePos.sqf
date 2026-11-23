/*
    Returns the ATL position an entry's instruction is anchored to: its grid, else its start grid, else its first
    static defense site. Returns [] when it has none.
*/
params [["_entry", createHashMap, [createHashMap]]];

private _instruction = [_entry getOrDefault ["instruction", []]] call RW_fnc_pairsToHashMap;
if (isNil "_instruction") exitWith { [] };

private _grid = _instruction getOrDefault ["grid", _instruction getOrDefault ["startGrid", ""]];
if (_grid isEqualTo "") then {
    private _sites = _instruction getOrDefault ["sites", []];
    if (_sites isNotEqualTo []) then { _grid = (_sites select 0) param [0, ""] };
};
if !(_grid isEqualType "") exitWith { [] };

[_grid] call RW_fnc_gridToPos
