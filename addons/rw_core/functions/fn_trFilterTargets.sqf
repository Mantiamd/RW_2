/*
    Makes a tracker group forget enemies it should not chase: anyone in an aircraft or in a vehicle above
    ignoreHeight, and any unit or vehicle whose class is in ignoreClassnames. Without this the trackers stop to
    shoot at passing helicopters and lose the trail. Server only; called periodically by RW_fnc_trHunt.
*/
params [["_group", grpNull, [grpNull]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer || {isNull _group}) exitWith {};

private _ignoreHeight = _settings get "ignoreHeight";
// Lower case, as RW_fnc_readSettings returns every list.
private _ignoreClasses = _settings get "ignoreClassnames";

{
    private _unit = _x;
    if (!alive _unit) then { continue };
    {
        private _vehicle = objectParent _x;
        private _forget = (toLower typeOf _x) in _ignoreClasses || {!isNull _vehicle && {
            _vehicle isKindOf "Air"
            || {((ASLToAGL getPosASL _vehicle) select 2) > _ignoreHeight}
            || {(toLower typeOf _vehicle) in _ignoreClasses}
        }};
        if (_forget) then { _unit forgetTarget _x };
    } forEach (_unit targets [true, 500]);
} forEach units _group;
