/*
    Refreshes RW_aa_guns with every live, server-local static weapon in the whitelist (or marked RW_aa_manage), so
    guns spawned after mission start by any system are picked up. Ignored guns stay in the list; RW_fnc_aaGunTick
    parks them, so the RW_aa_ignore switch takes effect within a second. Server only.
*/
// Another system can ask for a scan before the module has finished starting.
if (isNil "RW_aa_settings" || {isNil "RW_aa_gunTypes"}) exitWith {};

RW_aa_guns = (entities [["StaticWeapon"], [], false, true]) select {
    // doWatch, disableAI and fire only work where the crew is local.
    local _x && {
        (_x getVariable ["RW_aa_manage", false]) || {
            private _type = typeOf _x;
            private _managed = RW_aa_gunTypes get _type;
            if (isNil "_managed") then {
                _managed = ((RW_aa_settings get "gunWhitelist") findIf { _type isKindOf _x }) != -1;
                RW_aa_gunTypes set [_type, _managed];
            };
            _managed
        }
    }
};

{
    if (isNil {_x getVariable "RW_aa_firedEH"}) then {
        _x setVariable ["RW_aa_firedEH", _x addEventHandler ["Fired", {
            params ["_gun"];
            // Only shots the crew chose to fire mean the game AI is engaging; knowsAbout is unreliable for static
            // gunners, which open fire with it still around 1.5.
            if !(_gun getVariable ["RW_aa_burstActive", false]) then {
                _gun setVariable ["RW_aa_lastShot", time];
            };
            _gun setVariable ["RW_aa_firedAt", [time, _gun getVariable ["RW_aa_target", objNull]]];
        }]];
    };
} forEach RW_aa_guns;
