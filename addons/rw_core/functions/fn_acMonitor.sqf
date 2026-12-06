/*
    Per module: deletes gunners who have left the vehicle and walked too far, moves the crew onto the vehicle
    owner, and redraws debug markers. One pass covers every vehicle of the module so a marker update cannot
    wipe another vehicle's marker.
*/
params ["_args"];
_args params ["_id"];

private _module = (missionNamespace getVariable ["RW_ac_modules", createHashMap]) get _id;
if (isNil "_module") exitWith {};

private _settings = _module get "settings";
private _distance = _settings get "deletionDistance";
private _keep = [];

{
    _x params ["_vehicle", "_group"];
    if (isNull _vehicle) then {
        if (!isNull _group) then {
            ["acRelease", [_group]] call RW_fnc_tagGone;
            { if (!isNull _x) then { deleteVehicle _x } } forEach units _group;
            if (local _group) then { deleteGroup _group } else { [_group] remoteExec ["deleteGroup", groupOwner _group] };
        };
    } else {
        if (local _group) then {
            [_vehicle] call RW_fnc_acFollow;
        } else {
            if (!isNull _group && {groupOwner _group > 0}) then {
                [_vehicle] remoteExec ["RW_fnc_acFollow", groupOwner _group];
            };
        };

        private _crew = _vehicle getVariable ["RW_ac_crew", []];
        private _changed = false;
        {
            private _unit = _x;
            private _drop = isNull _unit || {!alive _unit};
            if (!_drop && {vehicle _unit != _vehicle} && {_distance > 0} && {_unit distance _vehicle > _distance}) then {
                _drop = true;
            };
            if (_drop) then {
                if (!isNull _unit) then {
                    if (alive _vehicle) then {
                        private _path = _unit getVariable ["RW_ac_turret", []];
                        if (_path isNotEqualTo []) then { _vehicle lockTurret [_path, false] };
                    };
                    ["acRelease", [_unit]] call RW_fnc_tagGone;
                    deleteVehicle _unit;
                };
                _changed = true;
            };
        } forEach _crew;

        if (_changed) then {
            _crew = _crew select { !isNull _x && {alive _x} };
            _vehicle setVariable ["RW_ac_crew", _crew, true];
            _vehicle setVariable ["RW_ac_locked", (_vehicle getVariable ["RW_ac_locked", []]) select {
                private _path = _x;
                _crew findIf { (_x getVariable ["RW_ac_turret", []]) isEqualTo _path } != -1
            }];
            if (_crew isEqualTo []) then {
                [_vehicle] call RW_fnc_acRelease;
            } else {
                _keep pushBack [_vehicle, _group];
            };
        } else {
            _keep pushBack [_vehicle, _group];
        };
    };
} forEach (_module get "assigned");
_module set ["assigned", _keep];

if (_settings get "debug") then {
    private _markers = [];
    {
        if (!isNull _x) then {
            _markers pushBack [
                "icon",
                getPosATL _x,
                "mil_dot",
                ["ColorWhite", "ColorGreen"] select (_x getVariable ["RW_ac_hasCrew", false]),
                format ["Crew %1", _id]
            ];
        };
    } forEach (_module get "vehicles");
    [_id, _markers] call RW_fnc_dbDraw;
};
