/*
    Per-frame handler (30 s interval): switches AI Tweaks flashlights on local units between day and night.
    Args: [last applied mode]
*/
params ["_args"];

private _mode = ["forceOff", "forceOn"] select (sunOrMoon < 0.5);
if (_mode isEqualTo (_args select 0)) exitWith {};
_args set [0, _mode];

{
    if (local _x && {_x getVariable ["RW_aiTweaks_flashlight", false]}) then {
        _x enableGunLights _mode;
    };
} forEach allUnits;
