/*
    Server-side restore. The client only says its unit is ready. The saved state is applied once per snapshot:
    the imported record on the first connect, and a later disconnect snapshot when they rejoin. A respawn asks
    again and is ignored while that snapshot is already used. A different side is left on the slot's own kit.
*/
if (!isServer) exitWith {};

params [["_unit", objNull, [objNull]]];

// remoteExecutedOwner is only valid in this call. The wait below has to be scheduled, so the owner is captured first.
private _caller = remoteExecutedOwner;
[_unit, _caller] spawn {
    params ["_unit", "_caller"];

    private _until = diag_tickTime + 30;
    waitUntil {
        missionNamespace getVariable ["RW_pp_ready", false] || {diag_tickTime > _until} || {isNull _unit}
    };
    if (isNull _unit || {!alive _unit} || {!isPlayer _unit}) exitWith {};
    if !(missionNamespace getVariable ["RW_pp_ready", false]) exitWith {};

    // A remoteExec from the host machine reports owner 0. Anywhere else the caller must own the unit they sent.
    private _localCall = _caller in [0, clientOwner];
    private _ownsUnit = if (_localCall) then { local _unit } else { owner _unit == _caller };
    if (!_ownsUnit) exitWith {};

    private _uid = getPlayerUID _unit;
    if (_uid isEqualTo "" || {RW_pp_consumed getOrDefault [_uid, false]}) exitWith {};

    private _record = RW_pp_players get _uid;
    if (isNil "_record") exitWith {};

    private _side = [_unit] call RW_fnc_ppSide;
    if ((_record get "side") != _side) exitWith {
        if (missionNamespace getVariable ["RW_pp_debug", false]) then {
            diag_log format ["RW Player Persistence: %1 (%2) is %3 and the save is %4, so it was not applied.",
                name _unit, _uid, _side, _record get "side"];
        };
    };

    // Read again so a wipe or a death during the wait cannot be applied after the record is gone.
    _record = RW_pp_players get _uid;
    if (isNil "_record" || {RW_pp_consumed getOrDefault [_uid, false]}) exitWith {};
    RW_pp_consumed set [_uid, true];

    private _savedPos = _record get "pos";
    private _pos = _savedPos;
    private _atSaved = [_savedPos] call RW_fnc_ppPosOk;
    private _move = _atSaved;
    if (!_atSaved) then {
        {
            if (!_move) then {
                private _asl = ATLToASL (_x # 1);
                if ([_asl] call RW_fnc_ppPosOk) then {
                    _pos = _asl;
                    _move = true;
                };
            };
        } forEach (missionNamespace getVariable ["RW_hb_areas", []]);
    };

    // remoteExec to 0 is every machine. The host reports owner 0 and must be addressed as this machine.
    private _target = _caller;
    if (_localCall) then { _target = clientOwner };
    [_unit, _pos, _record get "dir", _record get "loadout", _move] remoteExec ["RW_fnc_ppApply", _target];

    if (missionNamespace getVariable ["RW_pp_debug", false]) then {
        private _where = if (_atSaved) then {
            "at the saved position"
        } else {
            if (_move) then { "at a Home Base" } else { "with their gear only" };
        };
        diag_log format ["RW Player Persistence: restored %1 (%2) %3.", name _unit, _uid, _where];
    };
};
