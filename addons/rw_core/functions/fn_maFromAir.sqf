/*
    True when _who is an aircraft or sits in one: the shooter of a hit, nearby shot or kill on a Mobile AA crew.
    Aircraft are what the crew is there to fight with the gun, so they never make the crew stop
    and fight on foot.
*/
params [["_who", objNull, [objNull]]];

!isNull _who && {(_who isKindOf "Air") || {(objectParent _who) isKindOf "Air"}}
