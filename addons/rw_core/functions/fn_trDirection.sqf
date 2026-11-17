/*
    Returns the compass heading (0 to 360) a trail was heading along its last 3 footprints, or -1 when the trail is
    too short or the footprints don't move. _trail is a list of [position, time], oldest first.
    The average of the steps between the last 3 footprints points the same way as the last minus the third last,
    so only those two are compared. Using 3 rather than 2 smooths a single zigzag.
*/
params [["_trail", [], [[]]]];

if (count _trail < 2) exitWith { -1 };

private _from = (_trail select ((count _trail - 3) max 0)) select 0;
private _to = (_trail select (count _trail - 1)) select 0;
private _dx = (_to select 0) - (_from select 0);
private _dy = (_to select 1) - (_from select 1);
if ((abs _dx) + (abs _dy) < 0.1) exitWith { -1 };

((_dx atan2 _dy) + 360) % 360
