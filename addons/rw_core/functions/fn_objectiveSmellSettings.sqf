/*
    Reads the smell hint settings shared by the objectives and Camp from an Eden module (object) or an import
    instruction (hashmap): smellHints, smellRadius and smellMessages. Returns a hashmap for the owner's parser to
    merge. _defaultMessages are the owner's own messages, used when none are given; _defaultRadius must match the
    owner's config default. _label names the owner in warnings, for example "Destroy 'D1'".
*/
params ["_source", ["_label", "", [""]], ["_defaultMessages", [], [[]]], ["_defaultRadius", 100, [0]], ["_defaultHints", true, [true]]];

private _spec = [
    ["smellHints", "SmellHints", _defaultHints],
    ["smellRadius", "SmellRadius", _defaultRadius]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings set ["smellRadius", (_settings get "smellRadius") max 10];

// Read outside the spec because RW_fnc_readSettings lowercases lists and splits Eden text on spaces, which would
// break sentences apart. Eden text gives one message per line.
private _messages = if (_source isEqualType createHashMap) then {
    _source getOrDefault ["smellMessages", []]
} else {
    ((_source getVariable ["SmellMessages", ""]) splitString toString [10, 13]) apply { _x trim [" " + toString [9], 0] }
};
if (!(_messages isEqualType []) || {_messages findIf { !(_x isEqualType "") } != -1}) then {
    [format ["%1 setting 'smellMessages' must be a list of text, so its default is used.", _label]] call RW_fnc_warn;
    _messages = [];
};
_messages = _messages select { _x isNotEqualTo "" };
if (_messages isEqualTo []) then { _messages = _defaultMessages };
_settings set ["smellMessages", _messages];

_settings
