/*
    Where a tracked body or bag is now: [posATL, dir, ok]. Something dragged, carried or loaded as ACE cargo is
    attached to the man or vehicle that has it, so the top of the attachTo chain is read, and a man in a vehicle
    counts as the vehicle.

    ACE drags and carries a corpse through a clone: it moves the corpse 10 m under the ground, hides it, and
    attaches a live copy (class ace_dragging_clone, ace_dragging_original names the corpse) to the man. A hidden or
    sunk tracked body is looked up among the clones. ACE parks loaded cargo 100 m under its vehicle and a body it
    is bagging at [-5000, -5000]; those are never read as positions. When no good position is found, ok is false
    and the last one seen (the entry's pos and dir) comes back. Server only.
*/
params [["_obj", objNull, [objNull]], ["_entry", createHashMap, [createHashMap]]];

private _fallback = [_entry getOrDefault ["pos", [0, 0, 0]], _entry getOrDefault ["dir", 0], false];
if (isNull _obj) exitWith { _fallback };

private _top = _obj;

if (_obj isKindOf "CAManBase" && {isObjectHidden _obj || {((getPosATL _obj) select 2) < -2}}) then {
    private _clones = entities [["ace_dragging_clone"], [], true, false];
    private _index = _clones findIf { ((_x getVariable ["ace_dragging_original", []]) param [0, objNull]) isEqualTo _obj };
    _top = if (_index > -1) then { _clones select _index } else { objNull };
};
if (isNull _top) exitWith { _fallback };

private _guard = 0;
while { !isNull attachedTo _top && {_guard < 5} } do {
    _top = attachedTo _top;
    _guard = _guard + 1;
};
if (!isNull objectParent _top) then { _top = objectParent _top };

private _pos = getPosATL _top;
_pos params ["_posX", "_posY", "_posZ"];
if (_posZ < -2 || {_posX < -100} || {_posY < -100}) exitWith { _fallback };

[_pos, getDir _top, true]
