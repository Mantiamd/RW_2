/*
    Server-side init for the Side Chat module. One per mission. The import file's sideChat section replaces the
    Eden values entirely, the same way Weather works. There is no ID and no result: chat limits are a mission setting.

    This follows Weather rather than the instruction file set. Nothing is spawned and nothing is reported.
    Each client applies the limits from RW_fnc_initSideChat, because enableChannel and the chat handlers run
    on the player's machine. RW_sc_settings is left unset until this publish, so a client cannot apply an empty map.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_sc_active", false]) exitWith {
    ["Multiple Side Chat modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_sc_active = true;

private _import = ["sideChat"] call RW_fnc_getSettings;
private _settings = [[_logic, _import] select (count _import > 0)] call RW_fnc_scParseSettings;
RW_sc_settings = _settings;
publicVariable "RW_sc_settings";

// publicVariable does not reach a machine that connects later.
addMissionEventHandler ["PlayerConnected", {
    params ["", "", "", "_jip"];
    if (_jip) then {
        publicVariable "RW_sc_settings";
    };
}];

if (_settings get "debug") then {
    private _names = ["Global", "Side", "Command", "Group", "Vehicle", "Direct"];
    private _blocked = 0;
    {
        private _medium = _x;
        {
            private _side = _x;
            private _flags = (_settings get _medium) get _side;
            {
                if (_x) then {
                    _blocked = _blocked + 1;
                    diag_log format ["RW Side Chat: %1 %2 %3 is disabled.", _side, _medium, _names select _forEachIndex];
                };
            } forEach _flags;
        } forEach ["east", "west", "independent", "civilian"];
    } forEach ["text", "markers", "voice"];
    diag_log format ["RW Side Chat: on. %1 channel limits.", _blocked];
};

true
