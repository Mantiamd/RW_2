/*
    Client-side: copies the export text sent by the server to the clipboard.
*/
params [["_text", "", [""]]];

copyToClipboard _text;
systemChat "RW Core: Export copied to clipboard.";
