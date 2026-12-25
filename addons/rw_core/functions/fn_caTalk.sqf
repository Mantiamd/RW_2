/*
    Server transaction for one "Ask about the area". The client sends the civilian and the player; everything is decided
    here, so a client cannot choose the answer.

    How a resident answers was rolled when he was planned (refuse, nothing, or knows), so asking again, or asking again
    through another player, gets the same answer instead of a reroll. An answer is kept once given. A resident who
    "knows" but finds nothing in range this time says he knows nothing, and that is not kept, so a later ask can still
    find something the mission has produced since. The reply goes to the asking player only.

    The export counts a conversation, a refusal and what was told once per resident and player, so asking five times
    is one conversation. What was told is counted apart from the conversation: a resident can know nothing the first
    time a player asks and tell him something later.

    Each reply also turns him toward the player and plays one unarmed gesture. The village tick would put a working
    man back into his pose, or send a walking man on, so the reply pauses that tick for the same 8 seconds. The tick
    resumes the day he already had: a pose is put back, and a man who was walking has movement turned back on.
*/
if (!isServer) exitWith {};

params [["_unit", objNull, [objNull]], ["_player", objNull, [objNull]]];

if (isNull _unit || {!alive _unit} || {isNull _player} || {!alive _player} || {!isPlayer _player}) exitWith {};
if (_player distance _unit > 5) exitWith {};

private _resident = _unit getVariable "RW_ca";
private _village = _unit getVariable "RW_ca_village";
if (isNil "_resident" || {isNil "_village"}) exitWith {};
if ((_resident get "state") == "sleep") exitWith {};

private _settings = _village get "settings";
if !(_settings get "talkEnabled") exitWith {};

// Menu spam would otherwise queue replies on top of each other and fill the export.
if ((time - (_player getVariable ["RW_ca_lastTalk", -10])) < 3) exitWith {};
_player setVariable ["RW_ca_lastTalk", time];

private _reply = _resident get "reply";
private _topic = "nothing";
private _about = "";

if (_reply isNotEqualTo "") then {
    _topic = _resident get "givenTopic";
    _about = _resident get "givenAbout";
} else {
    // Keeps the answer: its text, what it was about and what it was about for the export.
    private _fnc_keep = {
        _resident set ["reply", _reply];
        _resident set ["givenTopic", _topic];
        _resident set ["givenAbout", _about];
    };

    switch (_resident get "disposition") do {
        case "refuse": {
            _reply = selectRandom (_settings get "refuseReplies");
            _topic = "refuse";
            call _fnc_keep;
        };
        case "knows": {
            private _answer = [_unit, _resident, _village] call RW_fnc_caAnswer;
            if (_answer isEqualTo []) then {
                _reply = selectRandom (_settings get "noInfoReplies");
            } else {
                _answer params ["_answerTopic", "_text", "_answerAbout"];
                _reply = _text;
                _topic = _answerTopic;
                _about = _answerAbout;
                call _fnc_keep;
            };
        };
        default {
            _reply = selectRandom (_settings get "noInfoReplies");
            call _fnc_keep;
        };
    };
};

// The first time this player asks this resident is a conversation. Repeats only hear the answer again.
private _uid = getPlayerUID _player;
private _talkedTo = _resident get "talkedTo";
private _changed = false;
if !(_uid in _talkedTo) then {
    _talkedTo pushBack _uid;
    _village set ["conversations", (_village get "conversations") + 1];
    if (_topic == "refuse") then { _village set ["refused", (_village get "refused") + 1] };
    _changed = true;
};

private _toldTo = _resident get "toldTo";
if (_topic in ["objective", "opfor"] && {!(_uid in _toldTo)}) then {
    _toldTo pushBack _uid;
    private _hours = floor dayTime;
    private _minutes = floor ((dayTime - _hours) * 60);
    private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };

    private _given = _village get "intelGiven";
    _given pushBack [
        ["topic", _topic],
        ["about", _about],
        ["player", name _player],
        ["uid", _uid],
        ["group", groupId group _player],
        ["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]],
        ["seconds", round time]
    ];
    // The newest few only, so a long mission cannot grow the export without limit.
    _village set ["intelGiven", _given select [(count _given - 10) max 0, 10]];
    _changed = true;
};
if (_changed) then { [_village] call RW_fnc_caReport };

// One-shots, chosen from what he actually said. A refusal waves the player off. A direction is told with the hands.
private _moves = ["Acts_CivilListening_1", "Acts_Ambient_Huh", "Acts_Ambient_Disagreeing"];
if (_topic == "refuse") then {
    _moves = ["Acts_Ambient_Dismissing", "Acts_Ambient_Defensive"];
};
if (_topic in ["objective", "opfor"]) then {
    _moves = ["Acts_CivilTalking_1", "Acts_CivilTalking_2", "Acts_Ambient_Agreeing", "Acts_Ambient_Approximate"];
};

// The first reply of a pause remembers how he stood, so a job pose can be given its direction back afterwards.
// A second reply only extends the pause, or it would save the direction he is now facing the player.
if ((_resident getOrDefault ["talkUntil", 0]) <= time) then {
    _resident set ["talkDir", getDir _unit];
    if !(_resident get "posed") then {
        _unit disableAI "MOVE";
        _resident set ["talkHeld", true];
    };
};
_resident set ["talkUntil", time + 8];
doStop _unit;
_unit setDir (_unit getDir _player);

// No JIP id, so a player who joins later does not replay a gesture that has finished. The tick clears it when the
// pause ends. Clearing it on this timer can land on the same frame the tick sends him walking, and cancel that step.
private _token = diag_tickTime;
_unit setVariable ["RW_ca_watch", _token];
[_unit, _player] remoteExec ["doWatch", _unit];
[_unit, selectRandom _moves] remoteExec ["playMoveNow", 0];
[{
    params ["_unit", "_token"];
    if (!isNull _unit && {alive _unit} && {(_unit getVariable ["RW_ca_watch", -1]) isEqualTo _token}) then {
        [_unit, objNull] remoteExec ["doWatch", _unit];
    };
}, [_unit, _token], 8] call CBA_fnc_waitAndExecute;

[_reply] remoteExec ["hint", _player];

if (_settings get "debug") then {
    diag_log format ["RW Civilian Activity '%1': %2 asked resident %3 (%4), answer '%5'.", _village get "id", name _player, _resident get "id", _resident get "job", _topic];
};
