/*
    Foot routes between Civilian Activity villages, so a wanderer is not sent somewhere he cannot walk.

    Called with a village just after it is created: queues a route to each village already in range, and back,
    using each village's own wander range. Called with no argument (the village tick): starts the next route,
    or gives up on one that has not come back within 30 s.

    calculatePath returns an agent, and PathCalculated fires on that agent, not on the mission. The handler is
    added inside isNil so it is attached before the path can finish, and the from/to pair is stored on the agent
    because the handler runs later and cannot see this script's variables. The engine fires the handler twice,
    so the first result removes it and deletes the agent. A route counts when its last point is within 50 m of
    the other village. Only one route is calculated at a time. Until a route is known, that village is not a
    destination. His own village always is. Server only.
*/
if (!isServer) exitWith {};

params [["_village", createHashMap, [createHashMap]]];

if (isNil "RW_ca_pathQueue") then { RW_ca_pathQueue = [] };

// A village argument enqueues. The tick calls this with none and only pumps the queue.
if (count _this > 0) then {
    private _others = missionNamespace getVariable ["RW_ca_villages", []];
    {
        private _other = _x;
        if ((_other get "id") == (_village get "id")) then { continue };
        private _distance = (_village get "centre") distance2D (_other get "centre");
        if (_distance <= ((_village get "settings") get "wanderRange")) then {
            RW_ca_pathQueue pushBack [_village, _other];
        };
        if (_distance <= ((_other get "settings") get "wanderRange")) then {
            RW_ca_pathQueue pushBack [_other, _village];
        };
    } forEach _others;
};

if (missionNamespace getVariable ["RW_ca_pathBusy", false]) exitWith {
    if (time > (missionNamespace getVariable ["RW_ca_pathSince", 0]) + 30) then {
        private _job = missionNamespace getVariable ["RW_ca_pathJob", []];
        private _agent = missionNamespace getVariable ["RW_ca_pathAgent", objNull];
        RW_ca_pathJob = [];
        RW_ca_pathAgent = objNull;
        RW_ca_pathBusy = false;
        // Clearing the job first means a late firing of the handler does not record a route after we gave up.
        if (!isNull _agent) then {
            _agent setVariable ["RW_ca_pathJob", []];
            _agent removeAllEventHandlers "PathCalculated";
            deleteVehicle _agent;
        };
        if (_job isNotEqualTo []) then {
            _job params ["_from", "_to"];
            (_from get "reachable") set [_to get "id", false];
            if ((_from get "settings") get "debug") then {
                diag_log format ["RW Civilian Activity '%1': no foot route to '%2' (the path did not come back).", _from get "id", _to get "id"];
            };
        };
        [] call RW_fnc_caPaths;
    };
};

if (RW_ca_pathQueue isEqualTo []) exitWith {};

private _job = RW_ca_pathQueue deleteAt 0;
_job params ["_from", "_to"];
RW_ca_pathJob = _job;
RW_ca_pathBusy = true;
RW_ca_pathSince = time;

private _fnc_asl = {
    private _pos = _this get "centre";
    ATLtoASL [_pos select 0, _pos select 1, 0]
};
private _fromAsl = _from call _fnc_asl;
private _toAsl = _to call _fnc_asl;

// Unscheduled so the handler is on the agent before PathCalculated can fire.
isNil {
    private _agent = calculatePath ["man", "CARELESS", _fromAsl, _toAsl];
    if (isNull _agent) exitWith {};
    RW_ca_pathAgent = _agent;
    _agent setVariable ["RW_ca_pathJob", _job];
    _agent addEventHandler ["PathCalculated", {
        params ["_agent", "_path"];
        private _job = _agent getVariable ["RW_ca_pathJob", []];
        if (_job isEqualTo []) exitWith {};
        _agent setVariable ["RW_ca_pathJob", []];
        _agent removeEventHandler ["PathCalculated", _thisEventHandler];
        deleteVehicle _agent;
        RW_ca_pathJob = [];
        RW_ca_pathAgent = objNull;
        RW_ca_pathBusy = false;

        _job params ["_from", "_to"];
        private _ok = false;
        if (_path isEqualType [] && {_path isNotEqualTo []}) then {
            private _end = _path select (count _path - 1);
            _ok = (_end distance2D (_to get "centre")) < 50;
        };
        (_from get "reachable") set [_to get "id", _ok];
        if ((_from get "settings") get "debug") then {
            diag_log format ["RW Civilian Activity '%1': foot route to '%2' %3.", _from get "id", _to get "id", ["is blocked", "is open"] select _ok];
        };
        [] call RW_fnc_caPaths;
    }];
};

// No agent means the request never started, so it must not sit in the queue as busy for 30 s.
if (isNull (missionNamespace getVariable ["RW_ca_pathAgent", objNull])) then {
    RW_ca_pathJob = [];
    RW_ca_pathBusy = false;
    (_from get "reachable") set [_to get "id", false];
    if ((_from get "settings") get "debug") then {
        diag_log format ["RW Civilian Activity '%1': no foot route to '%2' (no path agent).", _from get "id", _to get "id"];
    };
    [] call RW_fnc_caPaths;
};
