/*
    Builds the Map Index export: a header, the RW_2 version pair, then one [name, export] pair per section.
    Each export text is inserted as it is, not re-stringified, so the backend can hand each section to the
    parser it already has for that index. Takes [[sectionName, exportText], ...] and returns the bundle text.
    SQF strings stop just under 10 million characters, so a section that would push the bundle past that is left
    out with a warning instead of breaking the whole bundle.
*/
params [["_sections", [], [[]]]];

private _limit = 9900000;
private _total = 1000;
_sections = _sections select {
    _x params ["_name", "_text"];
    private _size = (count _text) + (count _name) + 8;
    if (_total + _size > _limit) then {
        [format ["Map Index left the %1 section out because it is %2 characters and the bundle can hold about %3 more. Make that scan smaller and run it again.",
            _name, (count _text) toFixed 0, (_limit - _total) toFixed 0]] call RW_fnc_warn;
        false
    } else {
        _total = _total + _size;
        true
    };
};

private _header = ["header", [
    ["type", "mapIndex"],
    ["map", worldName],
    ["worldSize", worldSize],
    ["formatVersion", 1],
    ["sections", _sections apply { _x select 0 }]
]];

// rwVersion sits beside the header, not in it, and is not a section.
private _parts = [str _header, str ["rwVersion", getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion")]];
{
    _x params ["_name", "_text"];
    _parts pushBack ("[" + str _name + "," + _text + "]");
} forEach _sections;

"[" + (_parts joinString ",") + "]"
