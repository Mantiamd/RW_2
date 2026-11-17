/*
    Draws a path on this machine's map as solid lines, for the indexing tools, which run on a player's machine.
    Markers are local so the drawing never reaches other players. System debug markers use RW_fnc_dbDraw instead,
    which also works on a dedicated server.
*/
params [["_points", [], [[]]], ["_prefix", "", [""]], ["_color", "ColorRed", [""]], ["_width", 8, [0]]];

if (!hasInterface) exitWith {};

for "_i" from 0 to (count _points - 2) do {
    private _a = _points select _i;
    private _b = _points select (_i + 1);
    private _marker = createMarkerLocal [format ["%1_%2", _prefix, _i], [((_a select 0) + (_b select 0)) / 2, ((_a select 1) + (_b select 1)) / 2]];
    _marker setMarkerShapeLocal "RECTANGLE";
    _marker setMarkerBrushLocal "SolidFull";
    _marker setMarkerColorLocal _color;
    _marker setMarkerDirLocal (_a getDir _b);
    _marker setMarkerSizeLocal [_width / 2, (_a distance2D _b) / 2];
};
