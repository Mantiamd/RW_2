/*
    Init for the Composition Grabber module. Developer tool: adds an ACE self-interaction that copies the
    composition around the player to the clipboard (RW_fnc_cgGrab). Single player or the host of a player-hosted
    session only.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

// copyToClipboard only works on the server in multiplayer, so the grabbing player has to be the host.
if (isDedicated) exitWith {
    ["Composition Grabber only works in single player or a player-hosted session, so it was skipped."] call RW_fnc_warn;
    true
};

if (!isNil "RW_compositionGrabber_settings") exitWith {
    ["Multiple Composition Grabber modules placed. Only the first is used."] call RW_fnc_warn;
    true
};

if !(isClass (configFile >> "CfgPatches" >> "ace_interact_menu")) exitWith {
    ["Composition Grabber needs ACE for its self-interaction menu, so it was skipped."] call RW_fnc_warn;
    true
};

private _spec = [
    ["radius", "Radius", 15],
    ["targetClassnames", "TargetClassnames", []],
    ["skipClassnames", "SkipClassnames", []]
];
private _settings = [_logic, _spec, "Composition Grabber"] call RW_fnc_readSettings;
_settings set ["radius", (_settings get "radius") max 1];
RW_compositionGrabber_settings = _settings;

// Added on this machine only, so other players in a hosted session don't get an action that can't copy for them.
// Added to the class rather than the player so the menu survives respawn.
private _actions = [
    ["RW_indexing", "RW Indexing", {}, ["ACE_SelfActions"]],
    ["RW_compositionGrabber", "Grab composition", { call RW_fnc_cgGrab }, ["ACE_SelfActions", "RW_indexing"]]
];
{
    _x params ["_id", "_label", "_statement", "_path"];
    private _action = [_id, _label, "", _statement, { true }] call ace_interact_menu_fnc_createAction;
    ["CAManBase", 1, _path, _action, true] call ace_interact_menu_fnc_addActionToClass;
} forEach _actions;

true
