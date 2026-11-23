/*
    Server side of the owner link. The client only says its unit is ready. Every munition still in place whose
    owner has this unit's UID is sent back to be linked, except those already in the unit's clacker list. A rejoin
    or a respawn is a new unit with an empty list, so it asks again and gets them all.
*/
if (!isServer) exitWith {};

params [["_unit", objNull, [objNull]]];

// remoteExecutedOwner is only valid in this call. The wait below has to be scheduled, so the owner is captured first.
private _caller = remoteExecutedOwner;
[_unit, _caller] spawn {
    params ["_unit", "_caller"];

    private _until = diag_tickTime + 30;
    waitUntil {
        missionNamespace getVariable ["RW_em_ready", false] || {diag_tickTime > _until} || {isNull _unit}
    };
    if (isNull _unit || {!alive _unit} || {!isPlayer _unit}) exitWith {};
    if !(missionNamespace getVariable ["RW_em_ready", false]) exitWith {};

    // A remoteExec from the host machine reports owner 0. Anywhere else the caller must own the unit they sent.
    private _localCall = _caller in [0, clientOwner];
    private _ownsUnit = if (_localCall) then { local _unit } else { owner _unit == _caller };
    if (!_ownsUnit) exitWith {};

    private _uid = getPlayerUID _unit;
    if (_uid isEqualTo "") exitWith {};

    private _linked = (_unit getVariable ["ace_explosives_clackers", []]) apply { _x param [0, objNull] };
    private _links = [];
    {
        _x params ["_explosive", "_record"];
        if (!isNull _explosive && {alive _explosive} && {(_record get "owner") == _uid}
            && {(_record get "detonator") isNotEqualTo ""} && {!(_explosive in _linked)}) then {
            _links pushBack [_explosive, _record get "detonator"];
        };
    } forEach RW_em_tracked;
    if (_links isEqualTo []) exitWith {};

    // remoteExec to 0 is every machine. The host reports owner 0 and must be addressed as this machine.
    private _target = [_caller, clientOwner] select _localCall;
    [_unit, _links] remoteExec ["RW_fnc_emLink", _target];

    if (missionNamespace getVariable ["RW_em_debug", false]) then {
        diag_log format ["RW Emplaced Munitions: sent %1 munition%2 to link to %3 (%4).",
            count _links, ["s", ""] select (count _links == 1), name _unit, _uid];
    };
};
