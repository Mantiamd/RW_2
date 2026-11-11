/*
    Client-side: mutes the player's ACE Medical moaning. Hit sounds are unaffected.
*/
params [["_settings", createHashMap, [createHashMap]]];

if !(_settings get "limitPainSounds") exitWith {};
if !(isClass (configFile >> "CfgPatches" >> "ace_medical_feedback")) exitWith {};

// ACE skips a moan while this timeout is in the future, so a far-future value mutes it for good.
private _apply = {
    params ["_unit"];
    _unit setVariable ["ace_medical_feedback_soundTimeoutmoan", 1e10];
};

[player] call _apply;
player addEventHandler ["Respawn", _apply];
