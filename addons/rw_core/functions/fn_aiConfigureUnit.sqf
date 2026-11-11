/*
    Applies the matching AI Tweaks profile to a unit. Only acts on the machine that owns the unit,
    and at most once per owner.
*/
params [["_unit", objNull, [objNull]]];

if (!local _unit || {!alive _unit} || {isPlayer _unit} || {!(_unit isKindOf "CAManBase")}) exitWith {};
if (_unit getVariable ["RW_aiTweaks_applied", false]) exitWith {};

private _sideProfiles = (missionNamespace getVariable ["RW_aiTweaks_profiles", createHashMap]) get (side group _unit);
if (isNil "_sideProfiles") exitWith {};

private _profile = (_sideProfiles get "byClass") getOrDefault [toLower typeOf _unit, _sideProfiles get "default"];
_unit setVariable ["RW_aiTweaks_applied", true];

// Inventory changes and broadcasts are global, so they happen once per unit rather than once per owner.
if !(_unit getVariable ["RW_aiTweaks_inventoryDone", false]) then {
    _unit setVariable ["RW_aiTweaks_inventoryDone", true, true];

    // Grenades are magazines and most other gear is items, so both are removed.
    {
        _unit removeMagazines _x;
        _unit removeItems _x;
    } forEach (_profile getOrDefault ["removeItems", []]);

    private _flashlight = _profile getOrDefault ["flashlight", ""];
    if (_flashlight isNotEqualTo "" && {primaryWeapon _unit isNotEqualTo ""}) then {
        _unit addPrimaryWeaponItem _flashlight;
        _unit setVariable ["RW_aiTweaks_flashlight", true, true];
    };

    if ((_profile getOrDefault ["animSpeedCoef", 1]) != 1) then {
        // setAnimSpeedCoef only affects the machine it runs on, so every machine needs it, including JIP.
        [_unit, _profile get "animSpeedCoef"] remoteExec ["setAnimSpeedCoef", 0, _unit];
    };
};

{ _unit setSkill [_x, _y] } forEach (_profile getOrDefault ["skills", createHashMap]);
{ _unit disableAI _x } forEach (_profile getOrDefault ["disableAI", []]);
if (_profile getOrDefault ["forceWalk", false]) then { _unit forceWalk true };
if (_profile getOrDefault ["forceStand", false]) then { _unit setUnitPos "UP" };

if (_unit getVariable ["RW_aiTweaks_flashlight", false]) then {
    _unit enableGunLights (["forceOff", "forceOn"] select (sunOrMoon < 0.5));
    if (isNil "RW_aiTweaks_flashlightHandler") then {
        RW_aiTweaks_flashlightHandler = [RW_fnc_aiFlashlights, 30, [""]] call CBA_fnc_addPerFrameHandler;
    };
};

if (_sideProfiles get "debug") then {
    diag_log format ["RW AI Tweaks: %1 (%2) configured with profile '%3'.", _unit, typeOf _unit, _profile getOrDefault ["name", "none"]];
};
