/*
    Builds the Map Index export: a header, the RW_2 version pair, then one [name, export] pair per section.
    Each export text is inserted as it is, not re-stringified, so the backend can hand each section to the
    parser it already has for that index. Takes [[sectionName, exportText], ...] and returns the bundle text.
*/
params [["_sections", [], [[]]]];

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
