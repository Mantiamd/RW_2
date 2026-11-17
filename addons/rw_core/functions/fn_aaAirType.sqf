/*
    Returns "helo", "plane" (propeller) or "" for an aircraft Smarter AA ignores, cached per classname.
    Jets are ignored because they arrive faster than their sound.
*/
params [["_air", objNull, [objNull]]];

private _type = typeOf _air;
private _airType = RW_aa_airTypes get _type;
if (!isNil "_airType") exitWith { _airType };

_airType = "";
// Parachutes inherit from Helicopter.
if !(_air isKindOf "ParachuteBase") then {
    if (_air isKindOf "Helicopter") then {
        _airType = "helo";
    } else {
        if (_air isKindOf "Plane" && {getNumber (configOf _air >> "maxSpeed") <= (RW_aa_settings get "propMaxSpeed")}) then {
            _airType = "plane";
        };
    };
};

RW_aa_airTypes set [_type, _airType];
_airType
