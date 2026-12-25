/*
    Applies the matching AI Tweaks profile to a unit. Only acts on the machine that owns the unit,
    and at most once per owner.
*/
params [["_unit", objNull, [objNull]]];

if (!local _unit || {!alive _unit} || {isPlayer _unit} || {!(_unit isKindOf "CAManBase")}) exitWith {};
if (_unit getVariable ["RW_ac_crew", false]) exitWith {};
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
        [_unit, "RW_fnc_aiAnimSpeed", [_profile get "animSpeedCoef"]] call RW_fnc_unitJip;
    };
};

// Courage and commanding take the Psych Warfare factor. It stays 1 until that side crosses its card threshold,
// and the profile value is the baseline so a later card does not multiply an already reduced skill.
private _morale = [side group _unit] call RW_fnc_pySkillFactor;
{
    private _value = _y;
    if (_x in ["courage", "commanding"]) then { _value = _y * _morale };
    _unit setSkill [_x, _value];
} forEach (_profile getOrDefault ["skills", createHashMap]);
{ _unit disableAI _x } forEach (_profile getOrDefault ["disableAI", []]);

// forceWalk does not survive a change of owner. The group flag is what stops that
// reapply from pinning a group that has already been released by a fight.
if (_profile getOrDefault ["forceWalk", false]) then {
    _unit setVariable ["RW_aiTweaks_forceWalk", true, true];
    private _group = group _unit;
    private _released = _group getVariable ["RW_aiTweaks_walkReleased", false];

    // Spawned into contact: do not pin them in the middle of a fight. The watch
    // covers anyone they notice later, because spotting fires no event handler.
    if (!_released && {local leader _group} && {!(_group getVariable ["RW_tracker_signalShot", false])}) then {
        private _enemy = leader _group findNearestEnemy leader _group;
        if (!isNull _enemy && {!(_enemy getVariable ["RW_signalTarget", false])}) then {
            [_group] call RW_fnc_aiReleaseWalk;
            _released = true;
        };
    };
    _unit forceWalk (!_released);

    // Handlers live on this machine only, so a unit coming back from a headless client must not stack a second set.
    if !(_unit getVariable ["RW_aiTweaks_walkEh", false]) then {
        _unit setVariable ["RW_aiTweaks_walkEh", true];
        _unit addEventHandler ["Fired", { [group (_this select 0)] call RW_fnc_aiReleaseWalk }];
        _unit addEventHandler ["FiredNear", { [group (_this select 0)] call RW_fnc_aiReleaseWalk }];
        _unit addEventHandler ["Hit", { [group (_this select 0)] call RW_fnc_aiReleaseWalk }];
    };

    if (isNil "RW_aiTweaks_walkWatch") then {
        RW_aiTweaks_walkWatch = [RW_fnc_aiWalkWatch, 5, []] call CBA_fnc_addPerFrameHandler;
    };
};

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
