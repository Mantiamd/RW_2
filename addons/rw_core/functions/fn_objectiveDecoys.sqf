/*
    Reads an objective's decoy sites from an Eden module (object) or an import instruction (hashmap) and returns
    them as a list of [pos, direction, composition entries]. A decoy is a site with the objective's defenders but
    not its objective, so players can't tell the real site from a distance.
    Import "decoys" is a list of [grid, direction, composition] with the last two optional, or of grids alone.
    Eden "DecoyGrids" is a list of grids. A decoy without its own direction or composition uses _direction and
    _composition (parsed entries). Decoys with an invalid grid are dropped with a warning.
*/
params ["_source", ["_composition", [], [[]]], ["_direction", 0, [0]], ["_label", "", [""]]];

private _raw = if (_source isEqualType createHashMap) then {
    _source getOrDefault ["decoys", []]
} else {
    ([_source getVariable ["DecoyGrids", ""]] call RW_fnc_parseList) apply { [_x] }
};
if !(_raw isEqualType []) exitWith {
    [format ["%1 decoys must be a list of [grid, direction, composition] entries, so no decoys are used.", _label]] call RW_fnc_warn;
    []
};

private _decoys = [];
{
    private _number = _forEachIndex + 1;
    private _entry = [_x, [_x]] select (_x isEqualType "");
    private _grid = if (_entry isEqualType []) then { _entry param [0, ""] } else { "" };
    private _pos = if (_grid isEqualType "") then { [_grid] call RW_fnc_gridToPos } else { [] };

    if (_pos isEqualTo []) then {
        [format ["%1 decoy %2 grid '%3' is not a valid 8-digit grid on this map, so that decoy is skipped.", _label, _number, _grid]] call RW_fnc_warn;
    } else {
        private _dir = _entry param [1, _direction];
        if !(_dir isEqualType 0) then { _dir = _direction };

        private _decoyComposition = _composition;
        private _own = _entry param [2, []];
        if (_own isNotEqualTo [] && {_own isNotEqualTo ""}) then {
            _decoyComposition = [_own, format ["%1 decoy %2", _label, _number]] call RW_fnc_parseComposition;
        };

        _decoys pushBack [_pos, _dir, _decoyComposition];
    };
} forEach _raw;

_decoys
