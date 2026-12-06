/*
    Logs men and vehicles a system spawned to the RPT, so a replay recording's units can be tied to their instruction
    by netId, and logs them again when they are deleted:
        RW Spawn <campaignId> <cycle> <instructionId> <netId>,<netId>,...
        RW Despawn <campaignId> <cycle> <instructionId> <reason> <netId>
    The campaign ID and the instruction ID are SQF strings in double quotes (a quote inside is doubled), because
    either may contain spaces. A long spawn list is split over several lines with the same head.

    RW_fnc_tagFrom calls this for everything it tags. People it must not tag, because the air and prisoner results
    would then count them (a Brightlight pilot, HVT and POW captives, Kit Carson, AI Crew gunners), are logged by
    calling this directly. _things holds units or vehicles. Only men and vehicles (land vehicles, static guns,
    aircraft, boats) are kept: animals, groups and other objects are not what a replay recorder tracks. One already
    logged (the RW_logFrom variable) is not logged again.

    The despawn reason is what RW_fnc_tagGone set before the delete, else "deleted" for a living man or an intact
    vehicle and "corpse" for a dead one (cleanup). The engine's deletes as the mission closes are not logged.
    Server only.
*/
params [["_id", "", [""]], ["_things", [], [[]]]];

if (!isServer || {_id isEqualTo ""}) exitWith {};

if (isNil "RW_tag_deletedHandler") then {
    RW_tag_ended = false;
    addMissionEventHandler ["MPEnded", { RW_tag_ended = true }];
    addMissionEventHandler ["Ended", { RW_tag_ended = true }];
    // Fires for every deleted entity, and only logged men and vehicles get past the first checks.
    RW_tag_deletedHandler = addMissionEventHandler ["EntityDeleted", {
        // Taken either way, as the bare object or in an array, because the event's argument shape is not documented.
        private _entity = if (_this isEqualType []) then { _this param [0, objNull] } else { _this };
        if (RW_tag_ended || {!(_entity isEqualType objNull)} || {isNull _entity}) exitWith {};
        private _from = _entity getVariable ["RW_logFrom", ""];
        if (_from isEqualTo "") exitWith {};
        private _why = _entity getVariable ["RW_goneWhy", ""];
        if (_why isEqualTo "") then { _why = ["corpse", "deleted"] select (alive _entity) };
        diag_log text format ["RW Despawn %1 %2 %3 %4 %5", str (missionNamespace getVariable ["RW_core_campaignId", ""]),
            (missionNamespace getVariable ["RW_core_cycle", -1]) toFixed 0, str _from, _why, netId _entity];
    }];
};

private _new = _things select {
    _x isEqualType objNull && {!isNull _x} && {(_x getVariable ["RW_logFrom", ""]) isEqualTo ""}
    && {_x isKindOf "CAManBase" || {_x isKindOf "AllVehicles" && {!(_x isKindOf "Man")}}}
};
if (_new isEqualTo []) exitWith {};
{ _x setVariable ["RW_logFrom", _id] } forEach _new;

private _head = format ["RW Spawn %1 %2 %3 ", str (missionNamespace getVariable ["RW_core_campaignId", ""]),
    (missionNamespace getVariable ["RW_core_cycle", -1]) toFixed 0, str _id];
private _netIds = _new apply { netId _x };
for "_i" from 0 to (count _netIds - 1) step 40 do {
    diag_log text (_head + ((_netIds select [_i, 40]) joinString ","));
};
