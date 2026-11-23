/*
    Client: builds the RW Test ACE self-interaction menu from the catalog.
        RW Test > <category> > <system> > Spawn at site / Spawn at map click / Teleport near / Teleport onto site /
                                          Show result / What to check / Mark passed / Mark failed
        RW Test > Tools > ...
*/
if (!hasInterface) exitWith {};
// Added to the player slot classes rather than the player object, so the menu survives respawn, and without
// inheritance, so the few hundred actions are not attached to every AI class. Run once per machine.
if (!isNil "RWT_menuBuilt") exitWith {};
RWT_menuBuilt = true;

private _classes = ["vn_b_men_sog_04", "vn_b_men_sog_09"];
_classes pushBackUnique typeOf player;

private _fnc_add = {
    params ["_path", "_name", "_label", ["_statement", {}], ["_args", []]];
    private _action = [_name, _label, "", _statement, { true }, {}, _args] call ace_interact_menu_fnc_createAction;
    { [_x, 1, _path, _action, false] call ace_interact_menu_fnc_addActionToClass } forEach _classes;
    _path + [_name]
};

private _root = [["ACE_SelfActions"], "RWT_root", "RW Test"] call _fnc_add;

{
    _x params ["_catKey", "_catTitle", "_entries"];
    private _cat = [_root, "RWT_c_" + _catKey, _catTitle] call _fnc_add;

    {
        private _key = _x get "key";
        private _isModule = (_x getOrDefault ["module", ""]) isNotEqualTo "";
        private _node = [_cat, "RWT_e_" + _key, _x get "title"] call _fnc_add;

        if (!_isModule) then {
            [_node, "RWT_spawn_" + _key, "Spawn at site", { [_this select 2] remoteExec ["RWT_fnc_spawn", 2] }, _key] call _fnc_add;
            if (_x getOrDefault ["movable", false]) then {
                [_node, "RWT_mapspawn_" + _key, "Spawn at map click", { ["mapSpawn", _this select 2] call RWT_fnc_tools }, _key] call _fnc_add;
            };
            [_node, "RWT_tpnear_" + _key, "Teleport near (outside trigger)", { [_this select 2, "near"] call RWT_fnc_teleport }, _key] call _fnc_add;
            [_node, "RWT_tpsite_" + _key, "Teleport onto site", { [_this select 2, "site"] call RWT_fnc_teleport }, _key] call _fnc_add;
            [_node, "RWT_result_" + _key, "Show result", { [_this select 2] remoteExec ["RWT_fnc_result", 2] }, _key] call _fnc_add;
        };
        [_node, "RWT_checks_" + _key, "What to check", { ["checks", _this select 2] call RWT_fnc_tools }, _key] call _fnc_add;
        [_node, "RWT_pass_" + _key, "Mark passed", { [_this select 2, "PASS"] remoteExec ["RWT_fnc_mark", 2] }, _key] call _fnc_add;
        [_node, "RWT_fail_" + _key, "Mark failed", { [_this select 2, "FAIL"] remoteExec ["RWT_fnc_mark", 2] }, _key] call _fnc_add;
    } forEach _entries;
} forEach (call RWT_fnc_catalog);

private _tools = [_root, "RWT_tools", "Tools"] call _fnc_add;
{
    _x params ["_name", "_label", "_statement", ["_args", []]];
    [_tools, "RWT_t_" + _name, _label, _statement, _args] call _fnc_add;
} forEach [
    ["hub", "Teleport to hub", { ["", "hub"] call RWT_fnc_teleport }],
    ["check", "Run health check", { [] remoteExec ["RWT_fnc_healthCheck", 2] }],
    ["smoke", "Smoke test: spawn every system", { [] remoteExec ["RWT_fnc_smokeTest", 2] }],
    ["report", "Copy test report", { [] remoteExec ["RWT_fnc_report", 2] }],
    ["markers", "Toggle RW debug markers", { ["markers"] call RWT_fnc_tools }],
    ["debug", "Toggle debug for new spawns", { ["srvDebug"] remoteExec ["RWT_fnc_tools", 2] }],
    ["god", "Toggle god mode", { ["god"] call RWT_fnc_tools }],
    ["hide", "Toggle hidden from AI", { ["hide"] call RWT_fnc_tools }],
    ["heal", "Full heal", { ["heal"] call RWT_fnc_tools }],
    ["arsenal", "Arsenal", { ["arsenal"] call RWT_fnc_tools }],
    ["zeus", "Zeus", { ["srvZeus"] remoteExec ["RWT_fnc_tools", 2] }],
    ["skip1", "Skip 1 hour", { ["srvSkip", 1] remoteExec ["RWT_fnc_tools", 2] }],
    ["skip6", "Skip 6 hours", { ["srvSkip", 6] remoteExec ["RWT_fnc_tools", 2] }],
    ["time1", "Time x1", { ["srvTimeMult", 1] remoteExec ["RWT_fnc_tools", 2] }],
    ["time10", "Time x10", { ["srvTimeMult", 10] remoteExec ["RWT_fnc_tools", 2] }],
    ["time60", "Time x60", { ["srvTimeMult", 60] remoteExec ["RWT_fnc_tools", 2] }],
    ["cleanup", "Delete AI within 1 km", { ["srvCleanup"] remoteExec ["RWT_fnc_tools", 2] }]
];
