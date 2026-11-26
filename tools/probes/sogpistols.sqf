/*
    Probe for tools\test-run.ps1 -Mode probe: which SOG Prairie Fire pistol classes exist, for the Logistics Route
    mule pistol (default vn_m1911 with vn_m1911_mag since 0.9.12)? The SOG files are encrypted, so the names are
    checked in game.
    1. Logs whether each candidate pistol and magazine class exists, the pistol's display name and the magazines it
       takes.
    2. Arms a test man the way a revealed mule is armed (RW_fnc_bcTry "arm") with the default pistol and logs what
       he holds.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server, single player or dedicated; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };

// 1. Candidate classes.
{
    _x params ["_weapon", "_magazine"];
    private _cfg = configFile >> "CfgWeapons" >> _weapon;
    format ["pistol %1: exists %2, name '%3', magazine %4 exists %5, takes %6",
        _weapon, isClass _cfg, getText (_cfg >> "displayName"), _magazine, isClass (configFile >> "CfgMagazines" >> _magazine),
        if (isClass _cfg) then { (getArray (_cfg >> "magazines")) select [0, 6] } else { [] }] call _log;
} forEach [
    ["vn_m1911", "vn_m1911_mag"],
    ["vn_tt33", "vn_tt33_mag"],
    ["vn_pm", "vn_pm_mag"],
    ["vn_m712", "vn_m712_mag"],
    ["vn_type64", "vn_type64_mag"],
    ["vn_m1895", "vn_m1895_mag"]
];

// 2. Arm a test man as a revealed mule.
private _group = createGroup [east, true];
private _man = _group createUnit ["vn_c_men_22", RWT_tp getPos [40, 0], [], 5, "NONE"];
removeAllWeapons _man;
["arm", _man, "vn_m1911", "vn_m1911_mag", 2, false, true, "west", 15] call RW_fnc_bcTry;
sleep 5;
format ["armed test man: weapons %1, handgun %2, magazines %3", weapons _man, handgunWeapon _man, magazines _man] call _log;
deleteVehicle _man;
deleteGroup _group;
