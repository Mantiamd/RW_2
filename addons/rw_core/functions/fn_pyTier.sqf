/*
    dormant while the factor is still full, broken once it has reached the floor, rattled in between.
    _floor is the same 0-1 multiplier fn_pyFactor returns, not the percent.
*/
params [["_factor", 1, [0]], ["_floor", 0.25, [0]]];

if (_factor >= 1) exitWith { "dormant" };
if (_factor <= (_floor + 0.0001)) exitWith { "broken" };
"rattled"
