/*
    Records every sensor still in place under the fixed ID "sensors". Called when one is planted, restored or
    recovered, and again from #rwexport so a sensor that rolled or was moved is read where it is now. sensors is
    every sensor still in the ground, restored ones included. removed lists each sensor that was imported or
    planted this session and is gone, with how, by whom and when (RW_fnc_snRemove). Both are sorted by id so two
    exports of the same session come out in the same order. With debug on, each sensor is drawn as a debug map marker.
*/
if (!isServer || {isNil "RW_sn_tracked"}) exitWith {};

RW_sn_tracked = RW_sn_tracked select { !isNull _x && {alive _x} && {!(_x getVariable ["RW_sn_removed", false])} };

private _rows = [];
private _markers = [];
{
    private _id = _x getVariable ["RW_sn_id", ""];
    private _pos = getPosATL _x;
    _rows pushBack [_id, [
        ["id", _id],
        ["type", _x getVariable ["RW_sn_type", ""]],
        ["pos", _pos],
        ["plantedDate", _x getVariable ["RW_sn_date", ""]],
        ["plantedTime", _x getVariable ["RW_sn_time", ""]],
        ["plantedBy", _x getVariable ["RW_sn_by", ""]],
        ["plantedByUid", _x getVariable ["RW_sn_byUid", ""]]
    ]];
    if (RW_sn_debug) then {
        _markers pushBack ["icon", _pos, "mil_dot", "ColorGreen", format ["%1 %2", _id, _x getVariable ["RW_sn_type", ""]], 0, 0.5];
    };
} forEach RW_sn_tracked;
_rows sort true;
private _removed = +RW_sn_removed;
_removed sort true;

["sensors", [
    ["type", "sensorSystem"],
    ["sensors", _rows apply { _x select 1 }],
    ["removed", _removed apply { _x select 1 }]
]] call RW_fnc_setResult;

if (RW_sn_debug) then {
    ["sensors", _markers] call RW_fnc_dbDraw;
};
