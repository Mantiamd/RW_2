/*
    The id of the Home Base whose exclusion cylinder holds an ATL position, or "" when none does. Checked as the
    prisoners result does (RW_fnc_hbContains with each RW_hb_areas entry's exclusion radius and height). A body
    or bag on the ground can read a little below the base's centre, which the cylinder's floor would reject, so
    the height is raised to the centre's first.
*/
params [["_pos", [0, 0, 0], [[]]]];

private _areas = missionNamespace getVariable ["RW_hb_areas", []];
private _index = _areas findIf {
    _x params ["", "_centre", "", "_radius", "_height"];
    [[_pos select 0, _pos select 1, (_pos select 2) max (_centre select 2)], _centre, _radius, _height] call RW_fnc_hbContains
};

if (_index < 0) exitWith { "" };
(_areas select _index) select 0
