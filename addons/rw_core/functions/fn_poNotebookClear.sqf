/*
    Clears every writable notebook page after the player confirms. Client only.
*/
if (!hasInterface) exitWith {};
if (isNil "RW_notebook_PAGES") exitWith {};

[] spawn {
    private _confirmed = [
        "Clear all notebook pages? This cannot be undone.",
        "Notebook",
        "Clear",
        "Cancel"
    ] call BIS_fnc_guiMessage;

    if (!_confirmed) exitWith {};

    RW_notebook_PAGES = [];
    RW_notebook_HEADERS = [];
    for "_i" from 0 to 11 do {
        RW_notebook_HEADERS pushBack "";
        RW_notebook_PAGES pushBack "";
    };
    RW_notebook_SPREAD = 0;
    call RW_fnc_poNotebookSave;

    // Closing the dialog captures the page on screen. Skip that, or the clear would be written back. Only while it is open:
    // left set, it would drop the page on screen the next time.
    if (!isNil "RW_notebook_OPEN" && {RW_notebook_OPEN}) then {
        RW_notebook_skipCapture = true;
        closeDialog 0;
    };

    hint "Notebook cleared.";
};
