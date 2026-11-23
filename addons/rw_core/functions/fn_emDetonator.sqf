/*
    The detonator item class for an ACE trigger, for example Command gives ACE_Clacker. A detonator _unit carries
    for that trigger wins, so a modded clacker is kept. Returns "" when none is known. Runs on any machine.
*/
params [["_unit", objNull, [objNull]], ["_trigger", "", [""]]];

if (_trigger isEqualTo "") exitWith { "" };

private _held = if (isNull _unit) then { [] } else {
    (_unit call ace_explosives_fnc_getDetonators) select {
        getText (configFile >> "CfgWeapons" >> _x >> "ace_explosives_triggerType") == _trigger
    }
};
if (_held isNotEqualTo []) exitWith { _held select 0 };

switch (_trigger) do {
    case "Command": { "ACE_Clacker" };
    case "MK16_Transmitter": { "ACE_M26_Clacker" };
    case "DeadManSwitch": { "ACE_DeadManSwitch" };
    default { "" };
};
