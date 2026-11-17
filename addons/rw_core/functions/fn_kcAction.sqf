/*
    Adds the Kit Carson ACE action to one informant. A class action on CAManBase does not show on the men who
    inherit from it, so the action is added to the unit itself. Runs on each player machine, including players
    who join later. Sent by RW_fnc_kcCreate with the unit as the JIP id.
*/
params [["_unit", objNull, [objNull]]];

if (!hasInterface || {isNull _unit}) exitWith {};
if (_unit getVariable ["RW_kc_action", false]) exitWith {};
_unit setVariable ["RW_kc_action", true];

// ACE prints a code display name as source. The label is fixed when the informant is created.
private _menu = _unit getVariable ["RW_kc_menu", []];
private _label = _menu param [0, "Ask about the area"];

private _action = [
    "RW_kitCarson",
    _label,
    "\a3\ui_f\data\igui\cfg\simpletasks\types\talk_ca.paa",
    {
        params ["_target", "_player"];
        private _menu = _target getVariable ["RW_kc_menu", []];
        if (_menu isEqualTo []) exitWith {};
        private _id = _target getVariable ["RW_kitCarson", ""];
        private _lines = _menu param [5, []];
        private _heard = _target getVariable ["RW_kc_heard", []];
        private _unheard = _lines select { !((_x select 0) in _heard) };
        private _seen = _player getVariable ["RW_kc_seen", []];
        private _key = [_id, _id + ":spent"] select (_lines isNotEqualTo [] && {_unheard isEqualTo []});
        private _text = [_menu select 1, _menu select 4] select (_key isNotEqualTo _id);
        if !(_key in _seen) then {
            _seen pushBack _key;
            _player setVariable ["RW_kc_seen", _seen];
            if (_text isNotEqualTo "") then { hint _text };
        };
    },
    {
        params ["_target"];
        alive _target && {(_target getVariable ["RW_kitCarson", ""]) isNotEqualTo ""}
    },
    {
        params ["_target", "_player"];
        private _menu = _target getVariable ["RW_kc_menu", []];
        private _id = _target getVariable ["RW_kitCarson", ""];
        private _lines = _menu param [5, []];
        private _heard = _target getVariable ["RW_kc_heard", []];
        private _unheard = _lines select { !((_x select 0) in _heard) };
        private _seen = _player getVariable ["RW_kc_seen", []];
        private _key = [_id, _id + ":spent"] select (_lines isNotEqualTo [] && {_unheard isEqualTo []});
        private _text = if (count _menu < 5) then { "" } else { [_menu select 1, _menu select 4] select (_key isNotEqualTo _id) };
        // insertChildren runs again while the menu stays open, so the line is shown once per player.
        if (_text isNotEqualTo "" && {!(_key in _seen)}) then {
            _seen pushBack _key;
            _player setVariable ["RW_kc_seen", _seen];
            hint _text;
        };

        // Lines still for sale: not yet bought, and every line they require has been bought. The line is copied
        // before findIf, because findIf reuses _x.
        private _available = [];
        {
            private _line = _x;
            private _requires = _line select 2;
            if !((_line select 0) in _heard) then {
                if (_requires findIf { !(_x in _heard) } == -1) then { _available pushBack _line };
            };
        } forEach (_menu param [5, []]);

        private _actions = [];
        {
            private _line = _x;
            private _child = [
                format ["RW_kc_%1", _line select 0],
                _line select 1,
                "\a3\ui_f\data\igui\cfg\simpletasks\types\intel_ca.paa",
                {
                    params ["_target", "_player", "_lineId"];
                    [_target, _player, _lineId] remoteExec ["RW_fnc_kcTalk", 2];
                },
                { true },
                {},
                _line select 0
            ] call ace_interact_menu_fnc_createAction;
            _actions pushBack [_child, [], _target];
        } forEach _available;
        _actions
    }
] call ace_interact_menu_fnc_createAction;

[_unit, 0, ["ACE_MainActions"], _action] call ace_interact_menu_fnc_addActionToObject;
