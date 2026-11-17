/*
    Clients: crew menu on each helicopter, the ground-request menu, and the casualty actions. An anchor entry
    waits until that object exists, and gives up if the rope is no longer down, so a player who joins after the
    hoist does not wait forever on a deleted anchor.
*/
params [["_entries", [], [[]]], ["_anchor", [], [[]]]];

if (!hasInterface) exitWith {};

if (isNil "RW_sb_classMenu") then {
    RW_sb_classMenu = true;

    // Nearest friendly AI pilot inside this helicopter's own ground band.
    RW_sb_pick = {
        params ["_player", "_phases"];
        private _best = objNull;
        private _bestDist = 1e9;
        {
            private _heli = _x;
            if (_heli getVariable ["RW_sb_enabled", false] && {(_heli getVariable ["RW_sb_phase", ""]) in _phases}) then {
                private _pilot = driver _heli;
                if (!isNull _pilot && {!isPlayer _pilot} && {([side group _player, side group _pilot] call BIS_fnc_sideIsFriendly)}) then {
                    private _dist = _player distance2D _heli;
                    private _alt = (getPosATL _heli select 2) - (getPosATL _player select 2);
                    if (_dist <= (_heli getVariable ["RW_sb_groundRadius", 50])
                        && {_alt >= (_heli getVariable ["RW_sb_groundMin", 5])}
                        && {_alt <= (_heli getVariable ["RW_sb_groundMax", 50])}
                        && {_dist < _bestDist}) then {
                        _best = _heli;
                        _bestDist = _dist;
                    };
                };
            };
        } forEach (_player nearEntities ["Helicopter", 1000]);
        _best
    };

    // Driver or a turret. Cargo does not count. The ACE conditions call this later, so it cannot be a private.
    RW_sb_crew = {
        params ["_heli", "_player"];
        _player == driver _heli || {(allTurrets _heli) findIf { _heli turretUnit _x == _player } != -1}
    };

    // Nearest dropped rope inside that helicopter's search radius.
    RW_sb_casualty = {
        params ["_origin"];
        private _best = objNull;
        private _bestDist = 1e9;
        {
            if (_x getVariable ["RW_sb_enabled", false] && {_x getVariable ["RW_sb_phase", ""] == "dropped"}) then {
                private _dist = _origin distance _x;
                if (_dist <= (_x getVariable ["RW_sb_searchRadius", 50]) && {_dist < _bestDist}) then {
                    _best = _x;
                    _bestDist = _dist;
                };
            };
        } forEach (_origin nearEntities ["Helicopter", 1000]);
        _best
    };

    private _ask = [ "RW_sb_ask", "STABO", "\a3\ui_f\data\IGUI\Cfg\Actions\arrow_down_gs.paa", {}, {
        params ["_target", "_player"];
        vehicle _player == _player && {!isNull ([_player, ["idle", "dropped"]] call RW_sb_pick)}
    } ] call ace_interact_menu_fnc_createAction;
    ["CAManBase", 1, ["ACE_SelfActions"], _ask, true] call ace_interact_menu_fnc_addActionToClass;

    private _askDrop = [ "RW_sb_ask_drop", "Ask pilot to drop", "\a3\ui_f\data\IGUI\Cfg\Actions\arrow_down_gs.paa", {
        params ["_target", "_player"];
        private _heli = [_player, ["idle"]] call RW_sb_pick;
        if (isNull _heli) exitWith {};
        [_heli, _player] remoteExec ["RW_fnc_sbDrop", 2];
    }, {
        params ["_target", "_player"];
        vehicle _player == _player && {!isNull ([_player, ["idle"]] call RW_sb_pick)}
    } ] call ace_interact_menu_fnc_createAction;
    ["CAManBase", 1, ["ACE_SelfActions", "RW_sb_ask"], _askDrop, true] call ace_interact_menu_fnc_addActionToClass;

    private _askRaise = [ "RW_sb_ask_raise", "Ask pilot to raise", "\a3\ui_f\data\IGUI\Cfg\Actions\arrow_up_gs.paa", {
        params ["_target", "_player"];
        private _heli = [_player, ["dropped"]] call RW_sb_pick;
        if (isNull _heli) exitWith {};
        [_heli, _player] remoteExec ["RW_fnc_sbRaise", 2];
    }, {
        params ["_target", "_player"];
        vehicle _player == _player && {!isNull ([_player, ["dropped"]] call RW_sb_pick)}
    } ] call ace_interact_menu_fnc_createAction;
    ["CAManBase", 1, ["ACE_SelfActions", "RW_sb_ask"], _askRaise, true] call ace_interact_menu_fnc_addActionToClass;

    private _unconscious = [ "RW_sb_casualty", "Attach to rope", "\a3\ui_f\data\IGUI\Cfg\Actions\arrow_up_gs.paa", {
        params ["_target", "_player"];
        private _heli = [_target] call RW_sb_casualty;
        if (isNull _heli) exitWith {};
        [_target, _heli, _player, false] remoteExec ["RW_fnc_sbAttach", 2];
    }, {
        params ["_target", "_player"];
        _target getVariable ["ACE_isUnconscious", false]
            && {!(_target getVariable ["RW_sb_on", false])}
            && {!isNull ([_target] call RW_sb_casualty)}
    } ] call ace_interact_menu_fnc_createAction;
    ["CAManBase", 0, ["ACE_MainActions"], _unconscious, true] call ace_interact_menu_fnc_addActionToClass;

    private _bag = [ "RW_sb_bag", "Attach to rope", "\a3\ui_f\data\IGUI\Cfg\Actions\arrow_up_gs.paa", {
        params ["_target", "_player"];
        private _heli = [_target] call RW_sb_casualty;
        if (isNull _heli) exitWith {};
        [_target, _heli, _player, true] remoteExec ["RW_fnc_sbAttach", 2];
    }, {
        params ["_target", "_player"];
        !(_target getVariable ["RW_sb_on", false]) && {!isNull ([_target] call RW_sb_casualty)}
    } ] call ace_interact_menu_fnc_createAction;
    ["ACE_bodyBagObject", 0, ["ACE_MainActions"], _bag, true] call ace_interact_menu_fnc_addActionToClass;
};

if (isNil "RW_sb_menus") then { RW_sb_menus = createHashMap };

{
    private _netId = _x;
    if !(_netId in RW_sb_menus) then {
        RW_sb_menus set [_netId, true];
        private _key = (_netId splitString ":") joinString "_";

        [{ !isNull objectFromNetId (_this select 0) }, {
            params ["_netId", "_key"];
            private _heli = objectFromNetId _netId;
            if (isNull _heli || {_heli getVariable ["RW_sb_crewMenu", false]}) exitWith {};
            _heli setVariable ["RW_sb_crewMenu", true];

            private _parent = [format ["RW_sb_%1", _key], "STABO", "\a3\ui_f\data\IGUI\Cfg\Actions\arrow_down_gs.paa", {}, {
                params ["_target", "_player"];
                _target getVariable ["RW_sb_enabled", false] && {[_target, _player] call RW_sb_crew}
            }] call ace_interact_menu_fnc_createAction;
            [_heli, 1, ["ACE_SelfActions"], _parent] call ace_interact_menu_fnc_addActionToObject;

            private _drop = [format ["RW_sb_%1_drop", _key], "Drop rope", "\a3\ui_f\data\IGUI\Cfg\Actions\arrow_down_gs.paa", {
                params ["_target", "_player"];
                [_target, _player] remoteExec ["RW_fnc_sbDrop", 2];
            }, {
                params ["_target", "_player"];
                if (_target getVariable ["RW_sb_phase", ""] != "idle") exitWith { false };
                if !([_target, _player] call RW_sb_crew) exitWith { false };
                private _alt = (getPosATL _target) select 2;
                _alt >= (_target getVariable ["RW_sb_minHeight", 3]) && {_alt <= (_target getVariable ["RW_sb_maxHeight", 35])}
            }] call ace_interact_menu_fnc_createAction;
            [_heli, 1, ["ACE_SelfActions", format ["RW_sb_%1", _key]], _drop] call ace_interact_menu_fnc_addActionToObject;

            private _raise = [format ["RW_sb_%1_raise", _key], "Raise rope", "\a3\ui_f\data\IGUI\Cfg\Actions\arrow_up_gs.paa", {
                params ["_target", "_player"];
                [_target, _player] remoteExec ["RW_fnc_sbRaise", 2];
            }, {
                params ["_target", "_player"];
                _target getVariable ["RW_sb_phase", ""] == "dropped" && {[_target, _player] call RW_sb_crew}
            }] call ace_interact_menu_fnc_createAction;
            [_heli, 1, ["ACE_SelfActions", format ["RW_sb_%1", _key]], _raise] call ace_interact_menu_fnc_addActionToObject;

            private _pull = [format ["RW_sb_%1_pull", _key], "Pull up", "\a3\ui_f\data\IGUI\Cfg\Actions\arrow_up_gs.paa", {
                params ["_target", "_player"];
                [_target, _player] remoteExec ["RW_fnc_sbBoard", 2];
            }, {
                params ["_target", "_player"];
                _target getVariable ["RW_sb_phase", ""] == "hanging" && {[_target, _player] call RW_sb_crew}
            }] call ace_interact_menu_fnc_createAction;
            [_heli, 1, ["ACE_SelfActions", format ["RW_sb_%1", _key]], _pull] call ace_interact_menu_fnc_addActionToObject;

            private _release = [format ["RW_sb_%1_release", _key], "Release", "\a3\ui_f\data\IGUI\Cfg\Actions\getout_ca.paa", {
                params ["_target", "_player"];
                [_target, false, _player] remoteExec ["RW_fnc_sbRelease", 2];
            }, {
                params ["_target", "_player"];
                if (_target getVariable ["RW_sb_phase", ""] != "hanging") exitWith { false };
                if !([_target, _player] call RW_sb_crew) exitWith { false };
                (getPosATL _target select 2) <= (_target getVariable ["RW_sb_releaseHeight", 8])
            }] call ace_interact_menu_fnc_createAction;
            [_heli, 1, ["ACE_SelfActions", format ["RW_sb_%1", _key]], _release] call ace_interact_menu_fnc_addActionToObject;
        }, [_netId, _key]] call CBA_fnc_waitUntilAndExecute;
    };
} forEach _entries;

if (_anchor isEqualTo []) exitWith {};
_anchor params ["_anchorNetId", "_heliNetId", ["_distance", 6, [0]]];

if (isNil "RW_sb_anchorMenus") then { RW_sb_anchorMenus = createHashMap };
if (_anchorNetId in RW_sb_anchorMenus) exitWith {};
RW_sb_anchorMenus set [_anchorNetId, true];

[
    {
        params ["_anchorNetId", "_heliNetId"];
        private _anchor = objectFromNetId _anchorNetId;
        if (!isNull _anchor) exitWith { true };
        private _heli = objectFromNetId _heliNetId;
        isNull _heli || {_heli getVariable ["RW_sb_phase", "idle"] != "dropped"}
    },
    {
        params ["_anchorNetId", "_heliNetId", "_distance"];
        private _anchor = objectFromNetId _anchorNetId;
        if (isNull _anchor || {_anchor getVariable ["RW_sb_menu", false]}) exitWith {};
        _anchor setVariable ["RW_sb_menu", true];
        private _key = (_anchorNetId splitString ":") joinString "_";

        // The menu distance is the attach distance. ACE would otherwise only offer the action within 2 m.
        private _action = [
            format ["RW_sb_clip_%1", _key],
            "Attach to rope",
            "\a3\ui_f\data\IGUI\Cfg\Actions\arrow_up_gs.paa",
            {
                params ["_target", "_player"];
                private _heli = _target getVariable ["RW_sb_heli", objNull];
                if (isNull _heli) exitWith {};
                [_player, _heli, _player, false] remoteExec ["RW_fnc_sbAttach", 2];
            },
            {
                params ["_target", "_player"];
                private _heli = _target getVariable ["RW_sb_heli", objNull];
                if (isNull _heli) exitWith { false };
                if (_heli getVariable ["RW_sb_phase", ""] != "dropped") exitWith { false };
                if (vehicle _player != _player) exitWith { false };
                if (_player getVariable ["RW_sb_on", false]) exitWith { false };
                if (_player distance _target > (_heli getVariable ["RW_sb_attachDistance", 6])) exitWith { false };
                count (_heli getVariable ["RW_sb_attached", []]) < (_heli getVariable ["RW_sb_maxAttachments", 8])
            },
            {},
            [],
            {[0, 0, 0]},
            _distance
        ] call ace_interact_menu_fnc_createAction;
        [_anchor, 0, ["ACE_MainActions"], _action] call ace_interact_menu_fnc_addActionToObject;
    },
    _anchor
] call CBA_fnc_waitUntilAndExecute;
