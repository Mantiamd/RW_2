/*
    The first living person in _units who is inside the zone cylinder and matches the trigger target.
    The trigger's own list is everyone of the trigger side, including AI and anyone above the ceiling, so the
    sound has to be placed on the unit that actually qualified.
*/
params [["_units", [], [[]]], ["_zone", createHashMap, [createHashMap]]];

private _settings = _zone get "settings";
if (isNil "_settings") exitWith { objNull };

private _pos = _zone get "pos";
private _target = _settings get "triggerTarget";
private _found = objNull;

{
    if (alive _x && {_x isKindOf "CAManBase"} && {
        [getPosATL _x, _pos, _settings get "radius", _settings get "height"] call RW_fnc_hbContains
    } && {
        switch (_target) do {
            case "players": { isPlayer _x };
            case "ai": { !isPlayer _x };
            case "both": { true };
            default { false };
        }
    }) exitWith { _found = _x };
} forEach _units;

_found
