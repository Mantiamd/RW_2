/*
    Clients: adds each terminal's ACE action. Leaving spectator, including with Esc, puts the camera, vision, side
    and unit filters back. The handler is registered once.
*/
params [["_entries", [], [[]]]];

if (!hasInterface) exitWith {};

if (isNil "RW_sp_exitHook") then {
    RW_sp_exitHook = ["ace_spectatorSet", {
        params ["_on", "_unit"];
        if (_on || {_unit != player}) exitWith {};
        call RW_fnc_spRestore;
    }] call CBA_fnc_addEventHandler;
};

if (isNil "RW_sp_added") then { RW_sp_added = createHashMap };

{
    private _entry = _x;
    _entry params ["_id", "_netId"];
    if !(_id in RW_sp_added) then {
        RW_sp_added set [_id, true];

        [{ !isNull objectFromNetId (_this select 1) }, {
            _this params ["_id", "_netId", "_text"];
            private _object = objectFromNetId _netId;
            if (isNull _object || {_object getVariable ["RW_sp_menu", false]}) exitWith {};
            _object setVariable ["RW_sp_menu", true];
            _object setVariable ["RW_sp_settings", _this];

            private _action = [format ["RW_sp_%1", _id], _text, "", {
                params ["_target"];
                [_target getVariable ["RW_sp_settings", []]] call RW_fnc_spEnter;
            }, { true }] call ace_interact_menu_fnc_createAction;
            [_object, 0, ["ACE_MainActions"], _action] call ace_interact_menu_fnc_addActionToObject;
        // One deleted before this player joined never comes, so the wait ends. A later message starts it again.
        }, _entry, 300, { RW_sp_added deleteAt (_this select 0) }] call CBA_fnc_waitUntilAndExecute;
    };
} forEach _entries;
