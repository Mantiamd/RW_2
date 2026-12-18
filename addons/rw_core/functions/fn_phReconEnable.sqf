/*
    Turns recon photos on: the SOG camera then records enemy troops, vehicles, static weapons, bodies and wrecks
    in frame on a film roll, which the Intel Turn-In reports. Called by the RW Core module, every Photograph objective
    and every turn-in point (RW_fnc_itAttach), so recon is on in any mission using them, with or without a turn-in;
    the first call does the setup, and any call with _debug logs each recon photo and each missed Photograph photo
    to the server RPT.
    Server only.

    The values are fixed rather than module settings, because they describe the camera rather than any one place:
        range        meters searched around the photographer
        minSize      a subject's largest on-screen extent, as a share of the screen height (0.015 is about 16 pixels
                     at 1080p: a standing man at about 150 m without zoom)
        maxSubjects  subjects recorded from one photo, nearest first
*/
params [["_debug", false, [false]]];

if (!isServer) exitWith {};

if (_debug) then {
    RW_photograph_reconDebug = true;
    // Public, so each photographer's machine reports photos that miss every Photograph target (RW_fnc_phMiss).
    missionNamespace setVariable ["RW_photograph_debug", true, true];
};

if (!isNil "RW_photograph_reconRange") exitWith {};

RW_photograph_reconRange = 500;
RW_photograph_filmClass = "rw_inv_film_roll";

// The Intel Turn-In only acts for players carrying a registered class.
if (isNil "RW_intel_classes") then { RW_intel_classes = createHashMap };
RW_intel_classes set [RW_photograph_filmClass, true];

private _recon = createHashMapFromArray [
    ["range", RW_photograph_reconRange],
    ["minSize", 0.015],
    ["maxSubjects", 40]
];
["", 0, _recon] remoteExec ["RW_fnc_phCamera", 0, "RW_photograph_recon"];
