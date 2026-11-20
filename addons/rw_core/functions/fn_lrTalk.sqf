/*
    Server transaction for one "Question the prisoner". The client sends the man and the player; everything is
    decided here, so a client cannot choose the answer. Rejected unless he is alive and handcuffed and the player is
    within 5 meters.

    Whether he cooperates was rolled when he spawned (escorts refuse more often). A cooperative man confirms the
    supply route and says what he did (boats, trucks or packs), and may give a rough direction the load was heading.
    He never names the next stash or the drop. The line is kept once given, so every player who asks hears the same
    words, and the export counts him once in questioned and once in refused or confirmed.
*/
if (!isServer) exitWith {};

params [["_unit", objNull, [objNull]], ["_player", objNull, [objNull]]];

if (isNull _unit || {!alive _unit} || {isNull _player} || {!alive _player} || {!isPlayer _player}) exitWith {};
if !(_unit getVariable ["ace_captives_isHandcuffed", false]) exitWith {};
if (_player distance _unit > 5) exitWith {};

private _route = _unit getVariable ["RW_lr_route", createHashMap];
if (count _route == 0) exitWith {};

// Menu spam would otherwise queue replies on top of each other.
if ((time - (_player getVariable ["RW_lr_lastTalk", -10])) < 3) exitWith {};
_player setVariable ["RW_lr_lastTalk", time];

private _line = _unit getVariable ["RW_lr_line", ""];
if (_line isEqualTo "") then {
    private _refused = (_unit getVariable ["RW_lr_answer", "refuse"]) == "refuse";
    if (_refused) then {
        _line = selectRandom [
            "He stares at the ground and says nothing.",
            """I am a farmer. I know nothing.""",
            "He shakes his head and will not speak.",
            """Kill me if you want. I will not talk."""
        ];
    } else {
        _line = switch (_unit getVariable ["RW_lr_role", "mule"]) do {
            case "boat": { """Yes, it is a supply route. I brought the boats down the river.""" };
            case "truck": { """Yes, it is a supply route. I drove the truck with the crates.""" };
            case "escort": { """Yes, it is a supply route. I was sent to guard the loads.""" };
            default { """Yes, it is a supply route. I carried packs along the trails.""" };
        };
        private _heading = _unit getVariable ["RW_lr_heading", ""];
        if (_heading isNotEqualTo "") then {
            _line = _line + format [" He points %1. ""The load was going that way.""", _heading];
        };
    };
    _unit setVariable ["RW_lr_line", _line];
    _route set ["questioned", (_route get "questioned") + 1];
    private _key = ["confirmed", "refused"] select _refused;
    _route set [_key, (_route get _key) + 1];
    [_route] call RW_fnc_lrReport;

    if ((_route get "settings") get "debug") then {
        diag_log format ["RW Logistics Route '%1': %2 questioned a %3, %4.", _route get "id", name _player, _unit getVariable ["RW_lr_role", "mule"], _key];
    };
};

[_line] remoteExec ["hint", _player];
