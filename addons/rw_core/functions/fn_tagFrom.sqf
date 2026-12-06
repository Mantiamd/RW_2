/*
    Marks what a system spawned or placed with its instruction ID (the RW_from variable), so the mission-wide
    results can tell which system a dead man, a destroyed vehicle or a prisoner belonged to (RW_fnc_airKilled,
    RW_fnc_prTick). _things holds groups, units or objects. A group tags itself, its men and the vehicles they are
    in or assigned to; a man tags the vehicle he is in or assigned to; any other object tags itself. A thing that
    already has a tag keeps it, so a man riding another system's truck doesn't take the truck over.
    The first call starts the mission-wide air kill handler, so a mission with no RW_2 systems runs none.
    Each man or vehicle tagged for the first time is also logged for replay checks (RW_fnc_tagLog).
    Server only.
*/
params [["_id", "", [""]], ["_things", [], [[]]]];

if (!isServer || {_id isEqualTo ""}) exitWith {};

if (isNil "RW_air_handler") then {
    RW_air_handler = -1;
    if (["air", "Air Kills"] call RW_fnc_claimId) then {
        // from -> [men killed, crediting group callsigns]
        RW_air_men = createHashMap;
        RW_air_destroyed = [];
        // Fires only when something dies, so it costs nothing while nobody is shooting. Weapon releases are not
        // watched: a gunship fires thousands of rounds a minute.
        RW_air_handler = addMissionEventHandler ["EntityKilled", { _this call RW_fnc_airKilled }];
    };
};

// Men and vehicles tagged by this call, for the RW Spawn lines.
private _logged = [];

private _fnc_tag = {
    if (!isNull _this && {(_this getVariable ["RW_from", ""]) isEqualTo ""}) then {
        _this setVariable ["RW_from", _id];
        // RW_fnc_tagLog keeps only men and vehicles.
        if (_this isEqualType objNull) then { _logged pushBack _this };
    };
};

private _fnc_man = {
    _this call _fnc_tag;
    (objectParent _this) call _fnc_tag;
    (assignedVehicle _this) call _fnc_tag;
};

{
    if (_x isEqualType grpNull) then {
        if (!isNull _x) then {
            _x call _fnc_tag;
            { _x call _fnc_man } forEach units _x;
        };
    } else {
        if (_x isKindOf "CAManBase") then { _x call _fnc_man } else { _x call _fnc_tag };
    };
} forEach _things;

[_id, _logged] call RW_fnc_tagLog;
