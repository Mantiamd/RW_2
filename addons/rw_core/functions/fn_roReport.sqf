/*
    Records the RONs set this session under the fixed ID "ron", sorted by UID so two exports of the same session come
    out in the same order. Imported saves are not written: one nobody moved to ends with this session. Called
    whenever the saves change. Also publishes [uid, side] for each imported save still waiting, so a leader's client
    knows when to show "Move Team to RON?".
*/
if (!isServer) exitWith {};
if (isNil "RW_ro_saves") exitWith {};

private _rows = [];
{
    private _record = RW_ro_saves get _x;
    // The UID first, to sort by: sort does not look inside the row's own [key, value] pairs.
    _rows pushBack [_x, [
        ["uid", _record get "uid"],
        ["name", _record get "name"],
        ["side", _record get "side"],
        ["group", _record get "group"],
        ["pos", _record get "pos"],
        ["dir", _record get "dir"],
        ["loadout", _record get "loadout"]
    ]];
} forEach keys RW_ro_saves;
_rows sort true;

["ron", [
    ["type", "ron"],
    ["players", _rows apply { _x select 1 }]
]] call RW_fnc_setResult;

private _movable = (keys RW_ro_imported) apply { [_x, (RW_ro_imported get _x) get "side"] };
_movable sort true;
if !(_movable isEqualTo (missionNamespace getVariable ["RW_ro_movableList", []])) then {
    RW_ro_movableList = _movable;
    publicVariable "RW_ro_movableList";
};
