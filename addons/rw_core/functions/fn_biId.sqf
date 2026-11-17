/*
    Stable building id from the model file name and a position rounded to a meter.
    The same building produces the same id on a later scan, so the backend can refer to it.
    The scan adds a numeric suffix when two buildings would otherwise share an id.
*/
params [["_model", "", [""]], ["_pos", [0, 0], [[]]]];

private _parts = (toLower _model) splitString "\/";
private _file = if (_parts isEqualTo []) then { "" } else { _parts select (count _parts - 1) };
private _dot = _file find ".";
if (_dot > 0) then { _file = _file select [0, _dot] };
if (_file isEqualTo "") then { _file = "building" };

format ["%1_%2_%3", _file, round (_pos select 0), round (_pos select 1)]
