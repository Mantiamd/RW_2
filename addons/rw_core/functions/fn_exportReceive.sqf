/*
    Client-side: shows the export text sent by the server in a selectable text box for the admin to copy.
*/
params [["_text", "", [""]]];

if (!createDialog "RW_Core_ExportDialog") exitWith {
    systemChat "RW Core: Could not open the export window.";
};

private _exportText = (findDisplay 76100) displayCtrl 1400;
_exportText ctrlSetText _text;
ctrlSetFocus _exportText;
_exportText ctrlSetTextSelection [0, count _text];
