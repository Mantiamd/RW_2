/*
    Lets go of one civilian vehicle. The vehicle stays in the world when it was shot, wrecked or taken, or when it
    was stuck where a player could see it. It is deleted only when it finished out of sight, got stuck out of
    sight, or the zone went quiet and no player of the trigger side is near.
    A fleeing driver is kept on the record until he is out of sight. Calling this twice does nothing the second time.
*/
params [["_record", createHashMap, [createHashMap]], ["_reason", "", [""]]];

if (_record getOrDefault ["released", false]) exitWith {};
_record set ["released", true];

private _traffic = _record get "traffic";
private _vehicle = _record get "vehicle";
private _driver = _record get "driver";
private _group = _record get "group";

{
    _x params ["_obj", "_event", "_id"];
    // Killed stays so a wreck that kills the driver a moment later still counts him. The handler counts once.
    if (_event != "Killed" && {!isNull _obj}) then { _obj removeEventHandler [_event, _id] };
} forEach (_record getOrDefault ["ehs", []]);

// The record stays on the object so that Killed handler can still find the instance. The tag is what the
// performance monitor counts, so clearing it drops a released car from the active total.
private _fnc_clear = {
    if (!isNull _this) then {
        _this setVariable ["RW_civilianTraffic", nil];
    };
};
{ _x call _fnc_clear } forEach ([_vehicle, _driver] + crew _vehicle + units _group);

if (_reason == "abandoned") then {
    _traffic set ["abandoned", (_traffic get "abandoned") + 1];
    [_traffic] call RW_fnc_ctReport;
};
if (_reason == "commandeered") then {
    _traffic set ["commandeered", (_traffic get "commandeered") + 1];
    [_traffic] call RW_fnc_ctReport;
};

private _delete = _reason in ["despawn", "done", "stuckFar"];
if (_delete) exitWith {
    [_reason, [_vehicle, _group]] call RW_fnc_tagGone;
    if (!isNull _vehicle) then {
        { _vehicle deleteVehicleCrew _x } forEach (crew _vehicle);
        deleteVehicle _vehicle;
    };
    { if (!isNull _x && {!isPlayer _x}) then { deleteVehicle _x } } forEach (units _group);
    if (!isNull _group && {units _group isEqualTo []}) then { deleteGroup _group };
    _record set ["state", "DROP"];
};

// Stuck in view of players: leave the car where it stopped and free the spawn slot.
if (_reason == "stuckNear" || {_reason == "dead"}) exitWith {
    private _hold = createGroup [civilian, true];
    {
        if (alive _x && {!isPlayer _x}) then {
            _x disableAI "MOVE";
            [_x] joinSilent _hold;
        };
    } forEach (units _group);
    if (!isNull _group && {units _group isEqualTo []}) then { deleteGroup _group };
    if (units _hold isEqualTo []) then { deleteGroup _hold };
    _record set ["state", "DROP"];
};

// Shot, taken or wrecked: the vehicle stays. Anyone still alive gets out and is removed later, out of sight.
private _people = (units _group) select { alive _x && {!isPlayer _x} };
if (_people isEqualTo []) exitWith {
    if (!isNull _group && {units _group isEqualTo []}) then { deleteGroup _group };
    _record set ["state", "DROP"];
};

private _flee = createGroup [civilian, true];
{
    _x enableAI "MOVE";
    _x setCaptive true;
    [_x] joinSilent _flee;
} forEach _people;
if (!isNull _group && {units _group isEqualTo []}) then { deleteGroup _group };

_record set ["group", _flee];
_record set ["driver", _people select 0];
_record set ["vehicle", objNull];
_record set ["state", "FLEE"];

// moveOut during the hit or get-in that caused this does not take. Next frame they are out and walking.
[{
    params ["_people", "_from"];
    {
        if (alive _x && {!isNull _from} && {vehicle _x == _from}) then {
            unassignVehicle _x;
            moveOut _x;
        };
        if (alive _x && {isNull objectParent _x}) then {
            _x doMove ([_x getPos [70 + random 50, random 360]] call RW_fnc_hbEdge);
        };
    } forEach _people;
}, [_people, _vehicle]] call CBA_fnc_execNextFrame;
