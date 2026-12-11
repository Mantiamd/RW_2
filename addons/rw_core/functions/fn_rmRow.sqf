/*
    One tracked entry as the export's row pairs, at the position last seen (pos and dir in the entry).
*/
params [["_entry", createHashMap, [createHashMap]]];

[
    ["id", _entry get "id"],
    ["kind", _entry get "kind"],
    ["class", _entry get "class"],
    ["unitClass", _entry get "unitClass"],
    ["loadout", +(_entry get "loadout")],
    ["face", _entry get "face"],
    ["pos", +(_entry get "pos")],
    ["dir", _entry get "dir"],
    ["diedDate", _entry get "diedDate"],
    ["diedTime", _entry get "diedTime"]
]
