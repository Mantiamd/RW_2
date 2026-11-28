/*
    Server side of "Move Team to RON?". Every living player in the leader's group who has an imported save on the
    same side is sent to their saved spot with their saved loadout, and that save is then gone. The save is used
    whatever happened since the session started, including a death or a new RON. Members without a
    save stay where they are. A saved spot that can no longer be stood on (a vehicle parked there, for example) is
    swapped for a group mate's spot, the leader's first. With none usable the member only gets their gear back.
*/
if (!isServer) exitWith {};

params [["_leader", objNull, [objNull]]];

if !([_leader, remoteExecutedOwner] call RW_fnc_roLeader) exitWith {};

private _group = group _leader;

// [unit, uid, record, spot ok]
private _movers = [];
{
    if (isPlayer _x && {alive _x} && {!(_x isKindOf "HeadlessClient_F")}) then {
        private _uid = getPlayerUID _x;
        if (_uid isNotEqualTo "" && {_uid in RW_ro_imported}) then {
            private _record = RW_ro_imported get _uid;
            if (!isNil "_record" && {(_record get "side") == ([_x] call RW_fnc_roSide)}) then {
                _movers pushBack [_x, _uid, _record, [_record get "pos"] call RW_fnc_roPosOk];
            };
        };
    };
} forEach units _group;

if (_movers isEqualTo []) exitWith {
    ["RON: No one in your group has a RON save to move to."] remoteExec ["systemChat", _leader];
};

// Spare spots for anyone whose own spot is unusable: the leader's first, then the rest in group order.
private _spare = [];
{
    _x params ["_unit", "", "_record", "_ok"];
    if (_ok) then {
        private _spot = [_record get "pos", _record get "dir", name _unit];
        if (_unit == _leader) then { _spare insert [0, [_spot]] } else { _spare pushBack _spot };
    };
} forEach _movers;

private _moved = [];
{
    _x params ["_unit", "_uid", "_record", "_ok"];
    private _pos = _record get "pos";
    private _dir = _record get "dir";
    private _note = "";
    if (!_ok) then {
        if (_spare isEqualTo []) then {
            _pos = [];
            _note = "RON: Your RON spot can't be stood on now, so you stay here with your RON gear.";
        } else {
            (_spare # 0) params ["_sparePos", "_spareDir", "_spareName"];
            _pos = _sparePos;
            _dir = _spareDir;
            _note = format ["RON: Your RON spot can't be stood on now, so you were moved to %1's spot.", _spareName];
        };
    };

    RW_ro_imported deleteAt _uid;

    // Targeting the unit runs it where the unit is local, which setUnitLoadout needs.
    [_unit, _pos, _dir, _record get "loadout"] remoteExec ["RW_fnc_roApply", _unit];
    if (_note isNotEqualTo "") then { [_note] remoteExec ["systemChat", _unit] };
    _moved pushBack (name _unit);

    if (RW_ro_debug) then {
        diag_log format ["RW RON: moved %1 (%2) %3.", name _unit, _uid,
            ["at their own spot", ["with their gear only", "at a group mate's spot"] select (_pos isNotEqualTo [])] select (!_ok)];
    };
} forEach _movers;

[] call RW_fnc_roReport;

private _text = format ["RON: %1 moved the team to the RON: %2.", name _leader, _moved joinString ", "];
{
    if (isPlayer _x) then { [_text] remoteExec ["systemChat", _x] };
} forEach units _group;
