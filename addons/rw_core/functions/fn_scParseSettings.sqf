/*
    Builds the Side Chat settings from the Eden module (object) or the import file's sideChat section (hashmap).
    Missing or invalid values use the defaults below. A Disable all box forces every channel on for that side
    and medium. The result is debug plus text, markers and voice, each a side hashmap of six booleans in
    channel order: Global, Side, Command, Group, Vehicle, Direct. True means that side cannot send.
*/
params ["_source"];

private _label = "Side Chat";
private _sides = [["east", "East"], ["west", "West"], ["independent", "Independent"], ["civilian", "Civilian"]];
private _media = [["text", "Text"], ["markers", "Markers"], ["voice", "Voice"]];
private _channels = ["Global", "Side", "Command", "Group", "Vehicle", "Direct"];

// [key, Eden variable, default]. The class names match RW_SC_CHANNELS in config.cpp.
private _spec = [["debug", "Debug", false]];
{
    _x params ["_key", "_pascal"];
    {
        _x params ["", "_sidePascal"];
        _spec pushBack [format ["%1%2All", _key, _sidePascal], format ["%1%2All", _pascal, _sidePascal], false];
        {
            _spec pushBack [format ["%1%2%3", _key, _sidePascal, _x], format ["%1%2%3", _pascal, _sidePascal, _x], false];
        } forEach _channels;
    } forEach _sides;
} forEach _media;

private _raw = [_source, _spec, _label] call RW_fnc_readSettings;

private _settings = createHashMapFromArray [["debug", _raw get "debug"]];
{
    _x params ["_key", "_pascal"];
    private _bySide = createHashMap;
    {
        _x params ["_sideKey", "_sidePascal"];
        private _all = _raw get format ["%1%2All", _key, _sidePascal];
        private _flags = _channels apply {
            _all || {_raw get format ["%1%2%3", _key, _sidePascal, _x]}
        };
        _bySide set [_sideKey, _flags];
    } forEach _sides;
    _settings set [_key, _bySide];
} forEach _media;

_settings
