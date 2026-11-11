/*
    Debug only: draws a circle on this machine's map. Markers are local so debug drawing never reaches other
    players; on a dedicated server nothing is drawn and the RPT log is the debug output.
    A marker with the same name is replaced, so repeated checks don't stack.
*/
params [["_name", "", [""]], ["_pos", [], [[]]], ["_radius", 10, [0]], ["_color", "ColorGreen", [""]], ["_brush", "Solid", [""]]];

if (!hasInterface) exitWith {};

deleteMarkerLocal _name;
private _marker = createMarkerLocal [_name, _pos];
_marker setMarkerShapeLocal "ELLIPSE";
_marker setMarkerBrushLocal _brush;
_marker setMarkerColorLocal _color;
_marker setMarkerSizeLocal [_radius, _radius];
