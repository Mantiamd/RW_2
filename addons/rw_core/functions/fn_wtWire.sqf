/*
    Hangs one wire from _from to _to (ATL positions on land) and returns [rope, fromHelper, toHelper] so the caller
    can remove it. A rope can only join two vehicles, so each end is a hidden ACE fast-roping helper. The helpers
    are neither attached to the pole nor frozen: the rope does not appear between attached or frozen objects.
    Server only.
*/
params [["_from", [], [[]]], ["_to", [], [[]]]];

private _helpers = [_from, _to] apply {
    private _helper = createVehicle ["ace_fastroping_helper", [0, 0, 0], [], 0, "CAN_COLLIDE"];
    _helper setPosATL _x;
    _helper allowDamage false;
    _helper hideObjectGlobal true;
    _helper
};
_helpers params ["_fromHelper", "_toHelper"];

// A metre of slack so the wire sags instead of pulling straight.
private _rope = ropeCreate [_fromHelper, [0, 0, 0], _toHelper, [0, 0, 0], (_from distance _to) + 1];

[_rope, _fromHelper, _toHelper]
