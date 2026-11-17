/*
    Records the Psych Warfare result under the fixed ID "psychWarfare". Called whenever the planted count changes.
    floor is the 0-1 multiplier, the same scale as factor, not the percent from the settings.
*/
if (isNil "RW_py_result") exitWith {};

private _result = RW_py_result;
["psychWarfare", [
    ["type", "psychWarfare"],
    ["status", _result get "status"],
    ["side", _result get "side"],
    ["planted", _result get "planted"],
    ["threshold", _result get "threshold"],
    ["factor", _result get "factor"],
    ["floor", _result get "floor"],
    ["tier", _result get "tier"],
    ["message", _result get "message"]
]] call RW_fnc_setResult;
