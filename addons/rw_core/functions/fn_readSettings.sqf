/*
    Reads a module's settings from an Eden module (object) or an import instruction (hashmap) and returns them as a
    hashmap keyed by setting name. Shared by every system that can be configured from either source, so they
    validate values the same way.
    Missing or invalid values use the spec default, with a warning when the value was present but wrong.

    _spec is a list of [key, Eden variable, default, allowed values]. The default also decides the expected type,
    and a list default makes the setting a list of lower-case text. Allowed values are optional.
    _label names the owner in warnings, for example "Convoy 'C1'".

    Range limits and cross-setting checks are left to the caller, because they differ per system.
    A "debug" setting is always true when the mission has a Debug module.
*/
params ["_source", "_spec", ["_label", "", [""]]];

private _fromImport = _source isEqualType createHashMap;
private _settings = createHashMap;

{
    _x params ["_key", "_var", "_default", ["_allowed", []]];

    private _value = if (_fromImport) then {
        _source getOrDefault [_key, _default]
    } else {
        _source getVariable [_var, _default]
    };

    if (_default isEqualType []) then {
        // Eden gives lists as text; the import file gives them as arrays.
        if (_value isEqualType "") then { _value = [_value] call RW_fnc_parseList };
        if (!(_value isEqualType []) || {_value findIf { !(_x isEqualType "") } != -1}) then {
            [format ["%1 setting '%2' must be a list of text, so its default is used.", _label, _key]] call RW_fnc_warn;
            _value = _default;
        } else {
            _value = _value apply { toLower _x };
        };
    } else {
        if !(_value isEqualType _default) then {
            [format ["%1 setting '%2' has the wrong type, so its default is used.", _label, _key]] call RW_fnc_warn;
            _value = _default;
        };
    };

    if (_allowed isNotEqualTo []) then {
        // == ignores case, so the import file can write "loop" or "LOOP"; the stored value uses the listed spelling.
        private _index = _allowed findIf { _x == _value };
        if (_index == -1) then {
            [format ["%1 setting '%2' value '%3' is not one of %4, so its default is used.", _label, _key, _value, _allowed]] call RW_fnc_warn;
            _value = _default;
        } else {
            _value = _allowed select _index;
        };
    };

    // A placed Debug module turns every system's debug on. Checking for the module here, rather than having it set a
    // flag, works whichever order the modules run in.
    if (_key == "debug") then {
        if (isNil "RW_debug_all") then { RW_debug_all = (entities "RW_Core_Debug") isNotEqualTo [] };
        if (RW_debug_all) then { _value = true };
    };

    _settings set [_key, _value];
} forEach _spec;

_settings
