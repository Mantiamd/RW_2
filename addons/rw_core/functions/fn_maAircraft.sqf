/*
    The helicopter or plane that _who is, or sits in; objNull for anything else. The game often names the pilot as a
    gunner's target, not his aircraft. A parachute is a "helicopter" to the engine, and does not count.
*/
params [["_who", objNull, [objNull]]];

if (isNull _who) exitWith { objNull };
private _air = if (isNull objectParent _who) then { _who } else { objectParent _who };
if (((_air isKindOf "Helicopter") || {_air isKindOf "Plane"}) && {!(_air isKindOf "ParachuteBase")}) then { _air } else { objNull }
