/*
    Turns a Kit Carson conversation into line hashmaps. _data is the list itself (import file) or the same list as
    text (Eden paste field). Empty means he only speaks the greeting.

    Each entry is a list of [key, value] pairs:
      id, text, reply
      requires   - line ids that must already have been bought this session
      item       - classname the player must carry; empty is free. The informant's items list names that classname
      consume    - take that item when the line is bought (default true)
      classes    - player classnames allowed to buy it; empty allows everyone
      demand     - reply when the item is missing; empty uses the informant's demand line
      refusal    - reply when the player is the wrong class; empty uses the informant's refusal line
      tip        - [about, grid], about an objective id and grid an 8-digit grid, recorded in the export

    A line can be bought once per mission session, by anyone on the server. Invalid entries are dropped with a
    warning. Returns the lines in order.
*/
params ["_data", ["_label", "", [""]]];

if (isNil "_data") then { _data = [] };

if (_data isEqualType "") then {
    private _text = _data trim [" " + toString [9, 10, 13], 0];
    _data = if (_text isEqualTo "") then { [] } else {
        private _parsed = parseSimpleArray _text;
        if !(_parsed isEqualType []) then {
            [format ["%1 conversation is not a list, so he has nothing to sell.", _label]] call RW_fnc_warn;
            _parsed = [];
        } else {
            // parseSimpleArray returns [] both for "[]" and for text it cannot read. An empty list has nothing
            // left once the brackets and spaces are removed.
            private _bare = (_text splitString ("[] " + toString [9, 10, 13])) joinString "";
            if (_parsed isEqualTo [] && {_bare isNotEqualTo ""}) then {
                [format ["%1 conversation is not valid data, so he has nothing to sell.", _label]] call RW_fnc_warn;
            };
        };
        _parsed
    };
};

if !(_data isEqualType []) exitWith {
    [format ["%1 conversation must be a list of lines, so he has nothing to sell.", _label]] call RW_fnc_warn;
    []
};

private _fnc_text = {
    params ["_row", "_key", "_fallback"];
    private _value = _row getOrDefault [_key, _fallback];
    if (_value isEqualType "") exitWith { _value trim [" ", 0] };
    [format ["%1 line setting '%2' must be text, so the default is used.", _label, _key]] call RW_fnc_warn;
    _fallback
};

private _parsed = [];
{
    private _number = _forEachIndex + 1;
    private _row = if (_x isEqualType createHashMap) then { _x } else { [_x] call RW_fnc_pairsToHashMap };
    if (isNil "_row") then {
        [format ["%1 conversation entry %2 is not a list of settings, so it is ignored.", _label, _number]] call RW_fnc_warn;
    } else {
        private _id = [_row, "id", ""] call _fnc_text;
        private _text = [_row, "text", ""] call _fnc_text;
        private _reply = [_row, "reply", ""] call _fnc_text;
        if (_id isEqualTo "" || {_text isEqualTo ""} || {_reply isEqualTo ""}) then {
            [format ["%1 conversation entry %2 needs an id, a choice and a reply, so it is ignored.", _label, _number]] call RW_fnc_warn;
        } else {
            private _requires = _row getOrDefault ["requires", []];
            if (_requires isEqualType "") then { _requires = [_requires] };
            if !(_requires isEqualType []) then {
                [format ["%1 line '%2' requires must be a list of line ids, so it requires nothing.", _label, _id]] call RW_fnc_warn;
                _requires = [];
            };
            _requires = _requires select { _x isEqualType "" };
            _requires = _requires apply { _x trim [" ", 0] };
            _requires = _requires select { _x isNotEqualTo "" };

            private _classes = _row getOrDefault ["classes", []];
            if (_classes isEqualType "") then { _classes = [_classes] call RW_fnc_parseList };
            if !(_classes isEqualType []) then {
                [format ["%1 line '%2' classes must be a list of classnames, so anyone can buy it.", _label, _id]] call RW_fnc_warn;
                _classes = [];
            };
            _classes = _classes select { _x isEqualType "" };
            _classes = _classes apply { toLower (_x trim [" ", 0]) };
            _classes = _classes select { _x isNotEqualTo "" };

            private _consume = _row getOrDefault ["consume", true];
            if !(_consume isEqualType true) then {
                [format ["%1 line '%2' consume must be true or false, so the item is taken.", _label, _id]] call RW_fnc_warn;
                _consume = true;
            };

            private _tip = [];
            private _tipRaw = _row getOrDefault ["tip", []];
            if !(_tipRaw isEqualTo [] || {_tipRaw isEqualTo ""}) then {
                private _tipRow = if (_tipRaw isEqualType createHashMap) then { _tipRaw } else { [_tipRaw] call RW_fnc_pairsToHashMap };
                private _about = "";
                private _grid = "";
                if (!isNil "_tipRow") then {
                    _about = [_tipRow, "about", ""] call _fnc_text;
                    private _gridText = [_tipRow, "grid", ""] call _fnc_text;
                    _grid = (_gridText splitString " ") joinString "";
                };
                if (_about isNotEqualTo "" && {_grid regexMatch "[0-9]{8}"}) then {
                    _tip = createHashMapFromArray [["about", _about], ["grid", _grid]];
                } else {
                    [format ["%1 line '%2' tip needs an about id and an 8-digit grid, so the tip is ignored.", _label, _id]] call RW_fnc_warn;
                };
            };

            _parsed pushBack createHashMapFromArray [
                ["id", _id],
                ["text", _text],
                ["reply", _reply],
                ["requires", _requires],
                ["item", toLower ([_row, "item", ""] call _fnc_text)],
                ["consume", _consume],
                ["classes", _classes],
                ["demand", [_row, "demand", ""] call _fnc_text],
                ["refusal", [_row, "refusal", ""] call _fnc_text],
                ["tip", _tip]
            ];
        };
    };
} forEach _data;

private _kept = [];
private _ids = [];
{
    private _id = _x get "id";
    if (_id in _ids) then {
        [format ["%1 line '%2' is listed twice, so the later one is ignored.", _label, _id]] call RW_fnc_warn;
    } else {
        _ids pushBack _id;
        _kept pushBack _x;
    };
} forEach _parsed;

{
    private _line = _x;
    private _requires = _line get "requires";
    private _unknown = _requires select { !(_x in _ids) };
    if (_unknown isNotEqualTo []) then {
        [format ["%1 line '%2' requires %3, which is not a line, so that requirement is ignored.", _label, _line get "id", _unknown joinString " "]] call RW_fnc_warn;
        _line set ["requires", _requires select { _x in _ids }];
    };
} forEach _kept;

// A line that requires itself, or a circle of lines, can never be offered. Left as written so the author sees it.
private _byId = createHashMap;
{ _byId set [_x get "id", _x] } forEach _kept;
private _checked = [];
private _fnc_visit = {
    params ["_id", "_stack"];
    if (_id in _stack) exitWith {
        [format ["%1 line '%2' is part of a loop in requires, so those lines can never be offered.", _label, _id]] call RW_fnc_warn;
        true
    };
    if (_id in _checked) exitWith { false };
    private _line = _byId get _id;
    if (isNil "_line") exitWith { false };
    private _cycle = (_line get "requires") findIf { [_x, _stack + [_id]] call _fnc_visit } != -1;
    _checked pushBack _id;
    _cycle
};
{ [_x get "id", []] call _fnc_visit } forEach _kept;

_kept
