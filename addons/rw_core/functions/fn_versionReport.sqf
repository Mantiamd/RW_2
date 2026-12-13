/*
    Server side of the RW_2 version check (RW_fnc_initVersionCheck). Every client on a build with the check calls
    this with its rwVersion, match or not, so the server knows which clients reported. A mismatch goes to the server
    RPT and to the admins (RW_fnc_versionTellAdmins).
*/
if (!isServer) exitWith {};
params [["_who", "", [""]], ["_theirs", "", [""]]];

if (isNil "RW_core_versionReported") then { RW_core_versionReported = createHashMap };
RW_core_versionReported set [remoteExecutedOwner, _theirs];

private _mine = getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion");
if (_theirs isEqualTo _mine) exitWith {};

private _text = format ["RW Core: %1 runs RW_2 %2, the server runs %3.", _who, _theirs, _mine];
diag_log format ["RW Version: MISMATCH owner %1: %2", remoteExecutedOwner, _text];
[_text] call RW_fnc_versionTellAdmins;
