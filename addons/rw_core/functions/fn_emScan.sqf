/*
    Reads the ACE clacker lists of _units and records each player as the owner of the tracked munitions in it.
    Clacker rows are [explosive, fuseTime, code, magazine, triggerName]. A munition in nobody's list keeps the
    owner it already has, so it stays theirs while they are away. One in several lists stays with the owner it has too,
    so two exports do not name different players. _uid is for a single unit whose player is leaving, when HandleDisconnect gives it and getPlayerUID may no longer. Server only.
*/
params [["_units", [], [[]]], ["_uid", "", [""]]];

if (!isServer || {isNil "RW_em_tracked"}) exitWith {};

private _given = _uid;
{
    private _unit = _x;
    private _uid = _given;
    if (_uid isEqualTo "" && {!isNull _unit}) then { _uid = getPlayerUID _unit };
    if (_uid isNotEqualTo "") then {
        {
            _x params [["_explosive", objNull], "", "", ["_magazine", ""], ["_trigger", ""]];
            if (_explosive isEqualType objNull && {!isNull _explosive}) then {
                private _index = RW_em_tracked findIf { (_x select 0) isEqualTo _explosive };
                if (_index != -1) then {
                    private _record = (RW_em_tracked select _index) select 1;
                    private _detonator = [_unit, _trigger] call RW_fnc_emDetonator;
                    private _owner = _record get "owner";
                    private _ownerHolds = _owner isNotEqualTo "" && {_owner isNotEqualTo _uid} && {allPlayers findIf {
                        getPlayerUID _x isEqualTo _owner
                            && {(_x getVariable ["ace_explosives_clackers", []]) findIf { (_x param [0, objNull]) isEqualTo _explosive } != -1}
                    } != -1};
                    if (_detonator isNotEqualTo "" && {!_ownerHolds}) then {
                        _record set ["owner", _uid];
                        _record set ["detonator", _detonator];
                    };
                    if (_trigger isEqualType "" && {_trigger isNotEqualTo ""}) then { _record set ["trigger", _trigger] };
                    if (_magazine isEqualType "" && {_magazine isNotEqualTo ""}) then { _record set ["magazine", _magazine] };
                };
            };
        } forEach (_unit getVariable ["ace_explosives_clackers", []]);
    };
} forEach _units;
