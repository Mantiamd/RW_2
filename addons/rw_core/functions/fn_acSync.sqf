/*
    Clients: adds the driver self-interaction menu to each enabled vehicle once that vehicle exists locally.
*/
params [["_entries", [], [[]]]];

if (!hasInterface) exitWith {};
if (isNil "RW_ac_menus") then { RW_ac_menus = createHashMap };

{
    private _netId = _x;
    if !(_netId in RW_ac_menus) then {
        RW_ac_menus set [_netId, true];
        private _key = (_netId splitString ":") joinString "_";

        [{ !isNull objectFromNetId (_this select 0) }, {
            params ["_netId", "_key"];
            private _vehicle = objectFromNetId _netId;
            if (isNull _vehicle || {_vehicle getVariable ["RW_ac_menu", false]}) exitWith {};
            _vehicle setVariable ["RW_ac_menu", true];

            private _show = {
                params ["_target", "_player"];
                _player == driver _target && {_target getVariable ["RW_ac_enabled", false]}
            };
            private _request = {
                params ["_target", "_player"];
                if (_player != driver _target) exitWith { false };
                if !(_target getVariable ["RW_ac_enabled", false]) exitWith { false };
                if (_target getVariable ["RW_ac_hasCrew", false]) exitWith { false };
                if (_target getVariable ["RW_ac_requireEngineOff", true] && {isEngineOn _target}) exitWith { false };
                true
            };
            private _dismiss = {
                params ["_target", "_player"];
                if (_player != driver _target) exitWith { false };
                if !(_target getVariable ["RW_ac_enabled", false]) exitWith { false };
                if !(_target getVariable ["RW_ac_hasCrew", false]) exitWith { false };
                if (_target getVariable ["RW_ac_requireEngineOff", true] && {isEngineOn _target}) exitWith { false };
                true
            };
            private _ask = {
                params ["_target", "_player"];
                [_target, _player] remoteExec ["RW_fnc_acRequest", 2];
            };
            private _drop = {
                params ["_target", "_player"];
                [_target, false, _player] remoteExec ["RW_fnc_acDismiss", 2];
            };

            private _parent = [format ["RW_ac_%1", _key], "Crew", "\a3\ui_f\data\IGUI\Cfg\Actions\getindriver_ca.paa", {}, _show] call ace_interact_menu_fnc_createAction;
            [_vehicle, 1, ["ACE_SelfActions"], _parent] call ace_interact_menu_fnc_addActionToObject;

            private _requestAction = [format ["RW_ac_%1_request", _key], "Request AI Crew", "\a3\ui_f\data\IGUI\Cfg\Actions\talk_ca.paa", _ask, _request] call ace_interact_menu_fnc_createAction;
            [_vehicle, 1, ["ACE_SelfActions", format ["RW_ac_%1", _key]], _requestAction] call ace_interact_menu_fnc_addActionToObject;

            private _dismissAction = [format ["RW_ac_%1_dismiss", _key], "Dismiss AI Crew", "\a3\ui_f\data\IGUI\Cfg\Actions\eject_ca.paa", _drop, _dismiss] call ace_interact_menu_fnc_createAction;
            [_vehicle, 1, ["ACE_SelfActions", format ["RW_ac_%1", _key]], _dismissAction] call ace_interact_menu_fnc_addActionToObject;
        // One deleted before this player joined never comes, so the wait ends. A later message starts it again.
        }, [_netId, _key], 300, { RW_ac_menus deleteAt (_this select 0) }] call CBA_fnc_waitUntilAndExecute;
    };
} forEach _entries;
