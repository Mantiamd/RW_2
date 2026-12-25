/*
    Client-side notebook: gives the item when asked, then adds the self-interaction, the keybinds and the page load.
    The menu shows when every player is given the item, or when this player is carrying it.
*/
params [["_settings", createHashMap, [createHashMap]]];

private _item = (_settings getOrDefault ["notebookItem", ""]) trim [" ", 0];
private _giveAll = _settings getOrDefault ["notebookGiveAll", false];
if (!_giveAll && {_item isEqualTo ""}) exitWith {};

private _apply = {
    params ["_unit"];
    if !(_giveAll) exitWith {};
    if (_item isNotEqualTo "" && {!([_unit, _item] call BIS_fnc_hasItem)}) then {
        _unit addItem _item;
    };
};

[player] call _apply;
player addEventHandler ["Respawn", {
    call RW_fnc_poNotebookLoad;
    if (isNil "RW_playerOptions_settings") exitWith {};
    if !(RW_playerOptions_settings getOrDefault ["notebookGiveAll", false]) exitWith {};
    private _carried = (RW_playerOptions_settings getOrDefault ["notebookItem", ""]) trim [" ", 0];
    if (_carried isNotEqualTo "" && {!([player, _carried] call BIS_fnc_hasItem)}) then {
        player addItem _carried;
    };
}];

call RW_fnc_poNotebookLoad;

RW_notebook_canUse = {
    if (isNil "RW_playerOptions_settings") exitWith { false };
    private _settings = RW_playerOptions_settings;
    if (_settings getOrDefault ["notebookGiveAll", false]) exitWith { true };
    private _item = (_settings getOrDefault ["notebookItem", ""]) trim [" ", 0];
    _item isNotEqualTo "" && {[player, _item] call BIS_fnc_hasItem}
};

if (isNil "RW_notebook_ready") then {
    RW_notebook_ready = true;

    if (!isNil "ace_interact_menu_fnc_createAction") then {
        private _action = [
            "RW_notebook",
            "Notebook",
            "\rw_core\ui\Notebook_square.paa",
            { [] call RW_fnc_poNotebookOpen },
            { [] call RW_notebook_canUse }
        ] call ace_interact_menu_fnc_createAction;
        ["CAManBase", 1, ["ACE_SelfActions"], _action, true] call ace_interact_menu_fnc_addActionToClass;
    };

    if (!isNil "CBA_fnc_addKeybind") then {
        [
            "RW",
            "RW_OpenNotebook",
            ["Open Notebook", "Open the personal notebook."],
            {
                if (!isNil "RW_notebook_OPEN" && {RW_notebook_OPEN}) exitWith {
                    closeDialog 0;
                    true
                };
                if !([] call RW_notebook_canUse) exitWith { false };
                [] call RW_fnc_poNotebookOpen;
                true
            },
            {},
            [49, [false, true, false]]
        ] call CBA_fnc_addKeybind;

        // Page Up and Page Down, because the arrow keys move the text cursor. While the notebook is open the keys reach its
        // dialog and not CBA, so RW_fnc_poNotebookOpen looks these up and runs them. CBA keeps the first default it saw in
        // the player's profile, which for the older IDs RW_NotebookPrev and RW_NotebookNext was the arrow keys.
        [
            "RW",
            "RW_NotebookPagePrev",
            ["Notebook Previous Page", "Go to the previous notebook spread while the notebook is open."],
            {
                if (isNil "RW_notebook_OPEN" || {!RW_notebook_OPEN}) exitWith { false };
                private _display = uiNamespace getVariable ["RW_Notebook_Display", displayNull];
                if (isNull _display) exitWith { false };
                private _capture = _display getVariable ["RW_notebook_CAPTURE", {}];
                [_display] call _capture;
                RW_notebook_SPREAD = (RW_notebook_SPREAD - 1) max 0;
                private _render = _display getVariable ["RW_notebook_RENDER", {}];
                [_display] call _render;
                true
            },
            {},
            [201, [false, false, false]]
        ] call CBA_fnc_addKeybind;

        [
            "RW",
            "RW_NotebookPageNext",
            ["Notebook Next Page", "Go to the next notebook spread while the notebook is open."],
            {
                if (isNil "RW_notebook_OPEN" || {!RW_notebook_OPEN}) exitWith { false };
                private _display = uiNamespace getVariable ["RW_Notebook_Display", displayNull];
                if (isNull _display) exitWith { false };
                private _capture = _display getVariable ["RW_notebook_CAPTURE", {}];
                [_display] call _capture;
                RW_notebook_SPREAD = (RW_notebook_SPREAD + 1) min (RW_notebook_TOTAL_SPREADS - 1);
                private _render = _display getVariable ["RW_notebook_RENDER", {}];
                [_display] call _render;
                true
            },
            {},
            [209, [false, false, false]]
        ] call CBA_fnc_addKeybind;
    };

    ["RW_notebookAnim", { _this call RW_fnc_poNotebookAnim }] call CBA_fnc_addEventHandler;
};
