/*
    Server side of "RON Here?". Saves every player in the leader's group as they stand now: position, direction and
    loadout. The save replaces that player's earlier RON from this session and goes out in the export. It does not
    touch an imported save from last session, which the leader can still move the team to. A member in a vehicle, in water or in the air is left out, because
    that spot could not be stood on next session. ACRE radio IDs are stripped, because a saved ID would collide
    with the radio issued next session. The whole group is told who was saved.
*/
if (!isServer) exitWith {};

params [["_leader", objNull, [objNull]]];

if !([_leader, remoteExecutedOwner] call RW_fnc_roLeader) exitWith {};

if (!isNull objectParent _leader) exitWith {
    ["RON: Get out of the vehicle before setting a RON."] remoteExec ["systemChat", _leader];
};

private _group = group _leader;
private _groupName = groupId _group;
private _saved = [];
private _skipped = [];

{
    // A dead member waiting to respawn can still be listed. Their save was already dropped at the death.
    if (isPlayer _x && {alive _x} && {!(_x isKindOf "HeadlessClient_F")}) then {
        private _uid = getPlayerUID _x;
        private _side = [_x] call RW_fnc_roSide;
        private _loadout = getUnitLoadout _x;
        private _why = switch (true) do {
            case (_uid isEqualTo ""): { "no player ID" };
            case (_side isEqualTo ""): { "no side" };
            case (!isNull objectParent _x): { "in a vehicle" };
            case (!([getPosASL _x] call RW_fnc_roPosOk)): { "not on solid ground" };
            case (!(_loadout isEqualType []) || {count _loadout < 10}): { "no loadout" };
            default { "" };
        };

        if (_why isEqualTo "") then {
            RW_ro_saves set [_uid, createHashMapFromArray [
                ["uid", _uid],
                ["name", name _x],
                ["side", _side],
                ["group", _groupName],
                ["pos", getPosASL _x],
                ["dir", getDir _x],
                ["loadout", [_loadout] call RW_fnc_rdFilterLoadout]
            ]];
            _saved pushBack (name _x);
        } else {
            _skipped pushBack format ["%1 (%2)", name _x, _why];
        };
    };
} forEach units _group;

if (_saved isNotEqualTo []) then { [] call RW_fnc_roReport };

private _text = if (_saved isEqualTo []) then {
    format ["RON: %1 set a RON but no one could be saved.", name _leader]
} else {
    format ["RON: %1 set a RON. Saved: %2.", name _leader, _saved joinString ", "]
};
if (_skipped isNotEqualTo []) then {
    _text = _text + format [" Not saved: %1.", _skipped joinString ", "];
};
{
    if (isPlayer _x) then { [_text] remoteExec ["systemChat", _x] };
} forEach units _group;

if (RW_ro_debug) then {
    diag_log format ["RW RON: %1 (%2) set a RON at %3. Saved %4. Skipped %5.",
        name _leader, _groupName, mapGridPosition _leader, _saved, _skipped];
};
