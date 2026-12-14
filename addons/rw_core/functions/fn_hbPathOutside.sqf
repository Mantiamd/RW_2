/*
    True when a route stays outside every Home Base exclusion area: each point, and the straight line between
    consecutive points sampled every 25 m (a boat or mule leg is steered straight between them). Server only;
    true everywhere when no base exists.
*/
params [["_points", [], [[]]]];

if ((missionNamespace getVariable ["RW_hb_areas", []]) isEqualTo []) exitWith { true };

private _clear = true;
for "_i" from 0 to (count _points - 1) do {
    private _b = _points select _i;
    if !([_b] call RW_fnc_hbOutside) exitWith { _clear = false };
    if (_i > 0) then {
        private _a = _points select (_i - 1);
        private _length = _a distance2D _b;
        private _dir = _a getDir _b;
        for "_d" from 25 to _length step 25 do {
            if !([_a getPos [_d, _dir]] call RW_fnc_hbOutside) exitWith { _clear = false };
        };
    };
    if (!_clear) exitWith {};
};
_clear
