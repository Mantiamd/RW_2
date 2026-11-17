/*
    Records a Kit Carson's current outcome for the export. Called whenever it changes. "heard" lists each line bought
    this session, in order: the line id, the player, the item they handed over, and the tip's objective id and grid
    when the line had one. The reply text is not stored; the backend already wrote it.
*/
params [["_informant", createHashMap, [createHashMap]]];

private _color = switch (_informant get "status") do {
    case "spent": { "ColorGrey" };
    case "dead": { "ColorRed" };
    default { "ColorCivilian" };
};
if (_informant get "debug") then {
    [_informant get "id", [[
        "icon",
        _informant get "pos",
        "mil_dot",
        _color,
        format ["Kit Carson %1", _informant get "id"]
    ]]] call RW_fnc_dbDraw;
};

[_informant get "id", [
    ["type", "kitCarson"],
    ["status", _informant get "status"],
    ["grid", _informant get "grid"],
    ["heard", (_informant get "heard") apply {
        [
            ["line", _x get "line"],
            ["player", _x get "player"],
            ["uid", _x get "uid"],
            ["group", _x get "group"],
            ["item", _x get "item"],
            ["about", _x get "about"],
            ["grid", _x get "grid"],
            ["at", _x get "at"]
        ]
    }]
]] call RW_fnc_setResult;
