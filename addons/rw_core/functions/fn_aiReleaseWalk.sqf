/*
    Releases force walk for a whole group. It stays off.

    Shots, hits and a known enemy call this. A tracker signal volley sets RW_tracker_signalShot
    on the firing group and must not count: those rounds are staged. The temporary target above
    the shooter is filtered by the caller, because another group hearing the shots should still be released.
    forceWalk only applies where the unit is local. The public flag lets every other owner clear its
    own units from RW_fnc_aiWalkWatch.
*/
params [["_group", grpNull, [grpNull]]];

if (isNull _group || {_group getVariable ["RW_tracker_signalShot", false]}) exitWith {};
if (_group getVariable ["RW_aiTweaks_walkReleased", false]) exitWith {};

_group setVariable ["RW_aiTweaks_walkReleased", true, true];

private _sideProfiles = (missionNamespace getVariable ["RW_aiTweaks_profiles", createHashMap]) get (side _group);
if (!isNil "_sideProfiles" && {_sideProfiles get "debug"}) then {
    diag_log format ["RW AI Tweaks: %1 released from force walk.", _group];
};

{
    if (local _x && {_x getVariable ["RW_aiTweaks_forceWalk", false]}) then {
        _x forceWalk false;
    };
} forEach units _group;
