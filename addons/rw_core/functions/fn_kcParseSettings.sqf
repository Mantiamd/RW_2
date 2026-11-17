/*
    Builds one Kit Carson's settings from an Eden module (object) or an import instruction (hashmap). Missing or
    invalid values use the defaults below. Returns nil, after a warning, when no living AI unit is synced and the
    classname to spawn is not infantry.

    "lines" is the conversation from RW_fnc_kcLines. "items" maps a payment classname to the noun he uses when he
    asks for it. "composition" is the parsed site dressing. "unit" is the synced AI unit, or objNull when one must
    be spawned. "person" is that spawn (RW_fnc_objectivePerson) and is absent when a unit is synced. "loadout" is
    import only; Eden uses the class gear or the synced unit's own gear.

    Each line can be bought once per mission session, server-wide. That lock is not read back from the import,
    because a new session starts the conversation over.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Kit Carson '%1'", _id];
private _fromImport = _source isEqualType createHashMap;

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    ["class", "Class", "C_man_1"],
    ["name", "Name", ""],
    ["face", "Face", ""],
    ["speaker", "Speaker", ""],
    ["actionText", "ActionText", "Ask about the area"],
    ["greeting", "Greeting", "You are not from this hamlet. Speak."],
    ["demand", "Demand", "Bring something worth my time."],
    ["refusal", "Refusal", "He looks at you blankly. You need a translator."],
    ["depleted", "Depleted", "I have nothing more for you."],
    // Import only: in Eden the module's own rotation is used, unless a synced unit supplies his facing.
    ["direction", "Direction", 0],
    ["clearRadius", "ClearRadius", 0],
    ["disableSimulation", "DisableSimulation", true]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

if ((_settings get "actionText") isEqualTo "") then {
    _settings set ["actionText", "Ask about the area"];
};
if ((_settings get "clearRadius") < 0) then {
    [format ["%1 clear radius is below 0, so 0 is used.", _label]] call RW_fnc_warn;
    _settings set ["clearRadius", 0];
};

private _conversation = if (_fromImport) then {
    _source getOrDefault ["conversation", []]
} else {
    _source getVariable ["Conversation", ""]
};
_settings set ["lines", [_conversation, _label] call RW_fnc_kcLines];

// Each entry is [classname, name]. The name is the noun in "Bring me the ledger." A line whose item is not listed
// keeps its written demand. A missing or empty list uses the same two watches as the Eden default.
private _itemData = if (_fromImport) then {
    _source getOrDefault ["items", []]
} else {
    _source getVariable ["Items", ""]
};
private _itemBlank = if (_itemData isEqualType "") then {
    (_itemData trim [" " + toString [9, 10, 13], 0]) isEqualTo ""
} else {
    _itemData isEqualTo []
};
if (_itemBlank) then {
    _itemData = [
        ["rtbf_sog_watch_1_bottom", "Seiko Watch bottom"],
        ["rtbf_sog_watch_1_top", "Seiko Watch top"]
    ];
};
private _items = [_itemData, _label] call {
    params ["_data", "_label"];
    if (isNil "_data") then { _data = [] };

    if (_data isEqualType "") then {
        private _text = _data trim [" " + toString [9, 10, 13], 0];
        _data = if (_text isEqualTo "") then { [] } else {
            private _parsed = parseSimpleArray _text;
            if !(_parsed isEqualType []) then {
                [format ["%1 items are not a list, so he names no payments.", _label]] call RW_fnc_warn;
                []
            } else {
                // parseSimpleArray returns [] both for "[]" and for text it cannot read.
                private _bare = (_text splitString ("[] " + toString [9, 10, 13])) joinString "";
                if (_parsed isEqualTo [] && {_bare isNotEqualTo ""}) then {
                    [format ["%1 items are not valid data, so he names no payments.", _label]] call RW_fnc_warn;
                };
                _parsed
            };
        };
    };

    if !(_data isEqualType []) exitWith {
        [format ["%1 items must be a list of [classname, name] entries, so he names no payments.", _label]] call RW_fnc_warn;
        createHashMap
    };

    private _named = createHashMap;
    {
        private _number = _forEachIndex + 1;
        private _entry = _x;
        private _class = "";
        private _name = "";
        private _ok = _entry isEqualType [] && {count _entry == 2};
        if (_ok) then {
            _class = _entry select 0;
            _name = _entry select 1;
            _ok = _class isEqualType "" && {_name isEqualType ""};
        };
        if (_ok) then {
            _class = toLower (_class trim [" ", 0]);
            _name = _name trim [" ", 0];
        };
        if (!_ok) then {
            [format ["%1 item entry %2 must be [classname, name], so it is ignored.", _label, _number]] call RW_fnc_warn;
        } else {
            if (_class isEqualTo "" || {_name isEqualTo ""}) then {
                [format ["%1 item entry %2 needs a classname and a name, so it is ignored.", _label, _number]] call RW_fnc_warn;
            } else {
                if (_class in _named) then {
                    [format ["%1 item '%2' is listed twice, so the later name is ignored.", _label, _class]] call RW_fnc_warn;
                } else {
                    _named set [_class, _name];
                };
            };
        };
    } forEach _data;
    _named
};
_settings set ["items", _items];

if (count _items > 0) then {
    {
        private _class = _x get "item";
        if (_class isNotEqualTo "" && {!(_class in _items)}) then {
            [format ["%1 line '%2' asks for '%3', which is not in his items, so he uses the demand text.", _label, _x get "id", _class]] call RW_fnc_warn;
        };
    } forEach (_settings get "lines");
};

private _composition = if (_fromImport) then {
    _source getOrDefault ["composition", []]
} else {
    _source getVariable ["Composition", ""]
};
_settings set ["composition", [_composition, _label] call RW_fnc_parseComposition];

private _synced = if (_fromImport) then { [] } else {
    (synchronizedObjects _source) select { _x isKindOf "CAManBase" && {!isPlayer _x} && {alive _x} }
};
if (count _synced > 1) then {
    [format ["%1 has %2 synced units, so only the first is used.", _label, count _synced]] call RW_fnc_warn;
};
private _unit = _synced param [0, objNull];
_settings set ["unit", _unit];

if (isNull _unit) then {
    private _loadout = if (_fromImport) then { _source getOrDefault ["loadout", []] } else { [] };
    private _person = [
        createHashMapFromArray [
            ["class", _settings get "class"],
            ["name", _settings get "name"],
            ["face", _settings get "face"],
            ["speaker", _settings get "speaker"],
            ["loadout", _loadout]
        ],
        _label
    ] call RW_fnc_objectivePerson;
    // exitWith would leave only this if, so a bad classname is dropped by returning nil below.
    if (isNil "_person") then {
        _settings = nil;
    } else {
        _settings set ["person", _person];
    };
};

_settings
