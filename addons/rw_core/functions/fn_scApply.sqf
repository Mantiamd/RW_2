/*
    Applies Side Chat on this client. Voice follows the local player's side and is reapplied when that unit
    or its group changes, which covers respawn and a side change. Text and marker handlers are installed once
    and read the published settings, so they keep working on the new unit.

    enableChannel leaves text on. Turning text off there also turns off markers, and scripted chat has to keep
    a channel. Player text is hidden by HandleChatMessage and player markers are removed by MarkerCreated.
    Both checks use the side of the sender's group (an unconscious or captive unit itself reads as civilian), so a blocked side cannot be read or seen by anyone. ACRE is not touched.

    The handlers are run later by the engine, so they cannot use variables from this script. Everything they
    need lives in missionNamespace.
*/
if (!hasInterface) exitWith {};
if (isNil "RW_sc_settings" || {isNull player}) exitWith {};

private _side = switch (side group player) do {
    case east: { "east" };
    case west: { "west" };
    case independent: { "independent" };
    default { "civilian" };
};
private _voice = (RW_sc_settings get "voice") getOrDefault [_side, [false, false, false, false, false, false]];
for "_i" from 0 to 5 do {
    // Text stays enabled so markers and scripted chat still have the channel. Voice is the second flag.
    _i enableChannel [true, !(_voice select _i)];
};

private _previous = missionNamespace getVariable ["RW_sc_voiceSide", ""];
if (RW_sc_settings get "debug" && {_previous isNotEqualTo _side}) then {
    diag_log format ["RW Side Chat: voice set for %1.", _side];
};
RW_sc_voiceSide = _side;

if (missionNamespace getVariable ["RW_sc_handlers", false]) exitWith {};
RW_sc_handlers = true;

// One notice per medium and channel, so a blocked player is told once and later attempts stay quiet.
RW_sc_notices = createHashMap;

addMissionEventHandler ["HandleChatMessage", {
    params ["_channel", "", "_from", "", "_person", "", "", "_forcedDisplay", "_isPlayerMessage"];

    if (_forcedDisplay) exitWith { false };
    if (!_isPlayerMessage) exitWith { false };
    if (_channel < 0 || {_channel > 5}) exitWith { false };
    if (isNull _person || {isNil "RW_sc_settings"}) exitWith { false };

    private _sender = switch (side group _person) do {
        case east: { "east" };
        case west: { "west" };
        case independent: { "independent" };
        default { "civilian" };
    };
    private _flags = (RW_sc_settings get "text") getOrDefault [_sender, [false, false, false, false, false, false]];
    if !(_flags select _channel) exitWith { false };

    private _names = ["Global", "Side", "Command", "Group", "Vehicle", "Direct"];
    if (_person isEqualTo player) then {
        private _key = format ["text:%1", _channel];
        if !(RW_sc_notices getOrDefault [_key, false]) then {
            RW_sc_notices set [_key, true];
            systemChat format ["Text on %1 is disabled.", _names select _channel];
        };
    };
    if (RW_sc_settings get "debug") then {
        diag_log format ["RW Side Chat: suppressed text on %1 from %2.", _names select _channel, _from];
    };
    true
}];

addMissionEventHandler ["MarkerCreated", {
    params ["_marker", "_channelNumber", "", "_local"];

    if (!_local) exitWith {};
    if (_channelNumber < 0 || {_channelNumber > 5}) exitWith {};
    if (isNil "RW_sc_settings" || {isNull player}) exitWith {};

    private _placer = switch (side group player) do {
        case east: { "east" };
        case west: { "west" };
        case independent: { "independent" };
        default { "civilian" };
    };
    private _flags = (RW_sc_settings get "markers") getOrDefault [_placer, [false, false, false, false, false, false]];
    if !(_flags select _channelNumber) exitWith {};

    // The placing client owns the marker, so this delete reaches every machine.
    deleteMarker _marker;
    private _names = ["Global", "Side", "Command", "Group", "Vehicle", "Direct"];
    private _key = format ["markers:%1", _channelNumber];
    if !(RW_sc_notices getOrDefault [_key, false]) then {
        RW_sc_notices set [_key, true];
        systemChat format ["Markers on %1 are disabled.", _names select _channelNumber];
    };
    if (RW_sc_settings get "debug") then {
        diag_log format ["RW Side Chat: blocked a marker on %1.", _names select _channelNumber];
    };
}];

["unit", { [] call RW_fnc_scApply }] call CBA_fnc_addPlayerEventHandler;
["group", { [] call RW_fnc_scApply }] call CBA_fnc_addPlayerEventHandler;
