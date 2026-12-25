/*
    Server-side init for the RW Core module. Enables the campaign system and loads the import file.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

// A second module is almost always a copy-paste mistake; using both would load the import twice.
if (missionNamespace getVariable ["RW_core_active", false]) exitWith {
    ["Multiple RW Core modules placed. Only the first is used."] call RW_fnc_warn;
    true
};

private _campaignId = _logic getVariable ["CampaignId", "RW_Campaign1"];
if (_campaignId isEqualTo "") then {
    ["Campaign ID is empty on the RW Core module."] call RW_fnc_warn;
};

RW_core_formatVersion = 1;
RW_core_campaignId = _campaignId;
RW_core_active = true;
publicVariable "RW_core_active";

// Recon photos are on in every campaign mission, whether or not it has a place to turn film in.
[false] call RW_fnc_phReconEnable;

// A script of its own, because a script error ends the script it happens in, and the lines below always have to run.
RW_core_importQueue = [];
private _load = [_campaignId] spawn RW_fnc_importLoad;
waitUntil { scriptDone _load };
[] call RW_fnc_importQueue;

// Set even when the import fails, so modules waiting on settings don't hang.
RW_core_importDone = true;

// Keeps a current copy of the export in the RPT from here on, for the backend to read instead of a pasted #rwexport.
[] call RW_fnc_exportAuto;

true
