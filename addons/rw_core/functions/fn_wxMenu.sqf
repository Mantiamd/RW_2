/*
    Clients: adds the Weather Control ACE menu to each published object. The server replaces this message when the
    module runs, and the JIP key delivers it to players who join later.
*/
params [["_adminOnly", true, [true]], ["_timeControl", true, [true]], ["_netIds", [], [[]]]];

if (!hasInterface) exitWith {};

RW_wx_adminOnly = _adminOnly;
RW_wx_timeControl = _timeControl;
if (isNil "RW_wx_objects") then { RW_wx_objects = createHashMap };

{
    private _netId = _x;
    if !(_netId in RW_wx_objects) then {
        RW_wx_objects set [_netId, true];

        // The object can be published before this machine has it, so wait rather than adding the menu to nothing.
        [{ !isNull objectFromNetId _this }, {
            private _object = objectFromNetId _this;
            if (isNull _object || {_object getVariable ["RW_wx_menu", false]}) exitWith {};
            _object setVariable ["RW_wx_menu", true];

            // Voted admins still see the entry and get the server's refusal. The server repeats this check.
            private _show = { !RW_wx_adminOnly || {isServer || {serverCommandAvailable "#kick"}} };
            private _parent = ["RW_wx", "Weather Control", "", {}, _show] call ace_interact_menu_fnc_createAction;
            [_object, 0, ["ACE_MainActions"], _parent] call ace_interact_menu_fnc_addActionToObject;

            {
                _x params ["_name", "_label"];
                private _statement = compile format ["['weather', '%1'] remoteExec ['RW_fnc_wxRequest', 2]", _name];
                private _action = [format ["RW_wx_%1", _name], _label, "", _statement, { true }] call ace_interact_menu_fnc_createAction;
                [_object, 0, ["ACE_MainActions", "RW_wx"], _action] call ace_interact_menu_fnc_addActionToObject;
            } forEach [
                ["clear", "Clear"],
                ["overcast", "Overcast"],
                ["lightrain", "Light rain"],
                ["thunderstorm", "Thunderstorm"],
                ["fog", "Fog"],
                ["densefog", "Dense fog"]
            ];

            if (RW_wx_timeControl) then {
                private _time = ["RW_wx_time", "Time", "", {}, { true }] call ace_interact_menu_fnc_createAction;
                [_object, 0, ["ACE_MainActions", "RW_wx"], _time] call ace_interact_menu_fnc_addActionToObject;

                {
                    _x params ["_name", "_label"];
                    private _statement = compile format ["['time', '%1'] remoteExec ['RW_fnc_wxRequest', 2]", _name];
                    private _action = [format ["RW_wx_time_%1", _name], _label, "", _statement, { true }] call ace_interact_menu_fnc_createAction;
                    [_object, 0, ["ACE_MainActions", "RW_wx", "RW_wx_time"], _action] call ace_interact_menu_fnc_addActionToObject;
                } forEach [
                    ["dawn", "Dawn 05:00"],
                    ["morning", "Morning 08:00"],
                    ["noon", "Noon 12:00"],
                    ["afternoon", "Afternoon 15:00"],
                    ["dusk", "Dusk 19:00"],
                    ["night", "Night 22:00"],
                    ["midnight", "Midnight 00:00"]
                ];
            };
        // One deleted before this player joined never comes, so the wait ends. A later message starts it again.
        }, _netId, 300, { RW_wx_objects deleteAt _this }] call CBA_fnc_waitUntilAndExecute;
    };
} forEach _netIds;
