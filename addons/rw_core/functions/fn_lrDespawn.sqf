/*
    Takes a Logistics Route load's carrier off the map. Server only.

    Without _release the load goes back to data where it is: its progress was kept up to date by RW_fnc_lrLive, so
    the clock carries on from there. This happens once no player is near, so the carrier is deleted at once.
    With _release the carrier is done with the load (handed over, arrived, or lost) but players may still be near,
    so it is left in the world and RW_fnc_lrTick deletes it once no trigger-side player is within
    deleteSafeDistance. Wrecks are never deleted.

    The load's receivers waiting for it (load "waiting") go the same way. A handoff still running is finished at
    once first (RW_fnc_lrHandoff), and going back to data the load's "packs" are read back from whoever holds them,
    so supplies lost or taken on the map stay lost.
*/
params [["_route", createHashMap, [createHashMap]], ["_load", createHashMap, [createHashMap]], ["_release", false, [false]]];

if (!isServer) exitWith {};

["finish", _route, _load, !_release] call RW_fnc_lrHandoff;
private _receivers = _load getOrDefault ["waiting", createHashMap];
private _receiverUnits = _receivers getOrDefault ["units", []];
private _receiverVehicle = _receivers getOrDefault ["vehicle", objNull];

if (!_release) then {
    // At a stash the receivers hold the supplies; on a leg, or at a drop where the truck waits, the carrier does.
    private _atPoint = (((_route get "stages") select (_load get "stage")) get "kind") == "point"
        && {!alive (_load getOrDefault ["vehicle", objNull])};
    private _units = if (_atPoint) then { _receiverUnits } else { _load getOrDefault ["units", []] };
    private _vehicle = if (_atPoint) then { _receiverVehicle } else { _load getOrDefault ["vehicle", objNull] };
    private _packs = (_units select {
        alive _x && {!(_x getVariable ["ace_captives_isHandcuffed", false])} && {!(_x getVariable ["RW_lr_revealed", false])}
    }) apply { ["read", _x] call RW_fnc_lrPacks };
    _packs = _packs select { _x isNotEqualTo [] };
    if (alive _vehicle) then { _packs append (["inventory", _vehicle, _load getOrDefault ["packs", []]] call RW_fnc_lrPacks) };
    // Nothing on the map means nothing was spawned to hold them, so the list stands.
    if (_units isNotEqualTo [] || {!isNull _vehicle}) then { _load set ["packs", _packs] };
};

if (_receiverUnits isNotEqualTo [] || {!isNull _receiverVehicle}) then {
    if (_release) then {
        (_route get "leftovers") pushBack createHashMapFromArray [
            ["units", _receiverUnits],
            ["vehicles", [[], [_receiverVehicle]] select (!isNull _receiverVehicle)],
            ["groups", _receivers getOrDefault ["groups", []]],
            ["after", 0],
            ["walk", false],
            ["radius", (_route get "settings") get "deleteSafeDistance"]
        ];
    } else {
        ["lrDespawn", [_receiverVehicle] + _receiverUnits] call RW_fnc_tagGone;
        if (alive _receiverVehicle) then {
            { _receiverVehicle deleteVehicleCrew _x } forEach (crew _receiverVehicle);
            deleteVehicle _receiverVehicle;
        };
        { if (!isNull _x) then { deleteVehicle _x } } forEach _receiverUnits;
        { if (!isNull _x && {units _x isEqualTo []}) then { deleteGroup _x } } forEach (_receivers getOrDefault ["groups", []]);
    };
};
_load set ["waiting", createHashMap];

// The boat stops being steered either way; a released boat just sits where it is.
private _column = _load getOrDefault ["column", createHashMap];
if (count _column > 0 && {!isNil "RW_boatRoute_columns"}) then {
    private _at = RW_boatRoute_columns find _column;
    if (_at != -1) then { RW_boatRoute_columns deleteAt _at };
};

private _vehicle = _load getOrDefault ["vehicle", objNull];
private _units = _load getOrDefault ["units", []];
private _groups = _load getOrDefault ["groups", []];

if (_release) then {
    (_route get "leftovers") pushBack createHashMapFromArray [
        ["units", _units],
        ["vehicles", [[], [_vehicle]] select (!isNull _vehicle)],
        ["groups", _groups],
        ["after", 0],
        ["walk", false],
        ["radius", (_route get "settings") get "deleteSafeDistance"]
    ];
} else {
    ["lrDespawn", [_vehicle] + _units] call RW_fnc_tagGone;
    if (alive _vehicle) then {
        _vehicle setVariable ["RW_boatRoute_deleting", true];
        { _vehicle deleteVehicleCrew _x } forEach (crew _vehicle);
        deleteVehicle _vehicle;
    };
    { if (!isNull _x) then { deleteVehicle _x } } forEach _units;
    { if (!isNull _x && {units _x isEqualTo []}) then { deleteGroup _x } } forEach _groups;
};

_load set ["live", false];
_load set ["units", []];
_load set ["groups", []];
_load set ["vehicle", objNull];
_load set ["column", createHashMap];

if (((_route get "settings") get "debug") && {!_release}) then {
    diag_log format ["RW Logistics Route '%1': load %2 went back to data on stage %3.", _route get "id", _load get "n", ((_route get "stages") select (_load get "stage")) get "number"];
};
