/*
    Tester tools from the RW Test > Tools menu. Actions starting with "srv" run on the server (sent there by the
    client); the rest run on the player's machine.
*/
params [["_action", "", [""]], ["_value", 0]];

if (_action select [0, 3] == "srv") exitWith {
    if (!isServer) exitWith {};
    private _owner = [0, remoteExecutedOwner] select isRemoteExecuted;
    if !([_owner] call RWT_fnc_allowed) exitWith {};
    private _target = [_owner, 2] select (_owner == 0);
    private _requester = if (_owner in [0, 2] && {hasInterface}) then { player } else {
        allPlayers param [allPlayers findIf { owner _x == _owner }, objNull]
    };

    switch (_action) do {
        case "srvSkip": {
            skipTime _value;
            [format ["RW Test: skipped %1 h, now %2.", _value, [daytime, "HH:MM"] call BIS_fnc_timeToString]] remoteExec ["systemChat", _target];
        };
        case "srvTimeMult": {
            setTimeMultiplier _value;
            [format ["RW Test: time multiplier x%1.", _value]] remoteExec ["systemChat", _target];
        };
        case "srvDebug": {
            // RW_fnc_readSettings reads this flag when a system is created, so it affects only later spawns.
            RW_debug_all = !(missionNamespace getVariable ["RW_debug_all", true]);
            [format ["RW Test: debug for systems spawned from now on is %1.", ["off", "on"] select RW_debug_all]] remoteExec ["systemChat", _target];
        };
        case "srvCleanup": {
            if (isNull _requester) exitWith {};
            // Men only, and nothing at the hub, so the AI Crew gunners and other facilities survive. Vehicles stay.
            private _hub = getMarkerPos "respawn_west";
            private _units = (allUnits + allDeadMen) select {
                !isPlayer _x && {_x distance2D _requester < 1000} && {_x distance2D _hub > 300}
            };
            { if (vehicle _x != _x) then { moveOut _x } } forEach _units;
            { deleteVehicle _x } forEach _units;
            [format ["RW Test: deleted %1 AI men within 1000 m. Spawned systems may spawn them again.", count _units]] remoteExec ["systemChat", _target];
        };
        case "srvZeus": {
            if (isNull _requester) exitWith {};
            if (isNull (getAssignedCuratorUnit rwt_curator) || {getAssignedCuratorUnit rwt_curator != _requester}) then {
                unassignCurator rwt_curator;
                _requester assignCurator rwt_curator;
            };
            ["openZeus"] remoteExec ["RWT_fnc_tools", _target];
        };
    };
};

switch (_action) do {
    case "god": {
        private _on = !(player getVariable ["RWT_god", false]);
        player setVariable ["RWT_god", _on, true];
        player allowDamage !_on;
        player setVariable ["ace_medical_allowDamage", !_on, true];
        systemChat format ["RW Test: god mode %1.", ["off", "on"] select _on];
    };
    case "hide": {
        // Captive units count as civilian, so RW triggers that check the player's side ignore you while this is on.
        private _on = !captive player;
        player setCaptive _on;
        systemChat format ["RW Test: hidden from AI %1. RW triggers ignore you while hidden.", ["off", "on"] select _on];
    };
    case "heal": {
        [player] call ace_medical_treatment_fnc_fullHealLocal;
        systemChat "RW Test: healed.";
    };
    case "arsenal": { [player, player, true] call ace_arsenal_fnc_openBox };
    case "markers": { [] remoteExec ["RW_fnc_dbRequest", 2] };
    case "openZeus": { [] spawn { sleep 0.5; openCuratorInterface } };
    case "checks": {
        private _entry = [_value] call RWT_fnc_entry;
        if (isNil "_entry") exitWith {};
        hint ((["What to check: " + (_entry get "title")] + ((_entry get "checks") apply { "- " + _x })) joinString "\n\n");
    };
    case "mapSpawn": {
        // One click on the map spawns the entry there; closing the map without clicking cancels.
        openMap true;
        systemChat format ["RW Test: click on the map to spawn %1.", _value];
        RWT_mapClickKey = _value;
        if (!isNil "RWT_mapClickHandler") then { removeMissionEventHandler ["MapSingleClick", RWT_mapClickHandler] };
        if (!isNil "RWT_mapCloseHandler") then { removeMissionEventHandler ["Map", RWT_mapCloseHandler] };
        RWT_mapClickHandler = addMissionEventHandler ["MapSingleClick", {
            params ["", "_pos"];
            removeMissionEventHandler ["MapSingleClick", _thisEventHandler];
            RWT_mapClickHandler = nil;
            openMap false;
            [RWT_mapClickKey, [_pos select 0, _pos select 1, 0]] remoteExec ["RWT_fnc_spawn", 2];
        }];
        // Closing the map without a click disarms the handler, so a later map click does not spawn anything.
        RWT_mapCloseHandler = addMissionEventHandler ["Map", {
            params ["_isOpened"];
            if (_isOpened) exitWith {};
            removeMissionEventHandler ["Map", _thisEventHandler];
            RWT_mapCloseHandler = nil;
            if (!isNil "RWT_mapClickHandler") then {
                removeMissionEventHandler ["MapSingleClick", RWT_mapClickHandler];
                RWT_mapClickHandler = nil;
                systemChat "RW Test: map spawn cancelled.";
            };
        }];
    };
    default { systemChat format ["RW Test: unknown tool '%1'.", _action] };
};
