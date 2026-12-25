/*
    Server transaction for one Kit Carson choice. The client sends the unit, the player and the line id. The line
    is claimed here before the item is taken, so two players buying the same line get it once. RW_fnc_kcAction sends it with
    remoteExecCall, so nothing runs between the check and the claim. The item is removed on the player's machine, where the inventory is local. A line with a tip is read to the whole group; the reply
    is the text, and the tip's grid is only for the export.

    Every reply turns him toward the buyer and plays one unarmed gesture. A later reply replaces it, and it is
    cleared once that reply has been up for 8 seconds. He has no other pose, so the clear returns him to standing.
*/
if (!isServer) exitWith {};

params [["_unit", objNull, [objNull]], ["_player", objNull, [objNull]], ["_lineId", "", [""]]];

if (isNull _unit || {!alive _unit} || {isNull _player} || {!alive _player} || {!isPlayer _player}) exitWith {};
if (_player distance _unit > 5) exitWith {};

private _informant = _unit getVariable "RW_kc";
if (isNil "_informant" || {(_informant get "status") == "dead"}) exitWith {};

private _matches = (_informant get "lines") select { (_x get "id") isEqualTo _lineId };
if (_matches isEqualTo []) exitWith {};
private _line = _matches select 0;

// One-shots. A loop would keep him gesturing after the hint is gone. No JIP id, so a player who joins later does not replay it.
private _movesTalk = ["Acts_CivilTalking_1", "Acts_CivilTalking_2", "Acts_Ambient_Agreeing", "Acts_Ambient_Approximate"];
private _movesRefuse = ["Acts_Ambient_Dismissing", "Acts_Ambient_Defensive"];
private _movesListen = ["Acts_CivilListening_1", "Acts_Ambient_Huh"];

// A later reply replaces the token, so the earlier release leaves the new gesture playing.
private _fnc_gesture = {
    params ["_moves"];
    _unit setDir (_unit getDir _player);
    private _token = diag_tickTime;
    _unit setVariable ["RW_kc_watch", _token];
    [_unit, _player] remoteExec ["doWatch", _unit];
    [_unit, selectRandom _moves] remoteExec ["playMoveNow", 0];
    [{
        params ["_unit", "_token"];
        if (!isNull _unit && {alive _unit} && {(_unit getVariable ["RW_kc_watch", -1]) isEqualTo _token}) then {
            [_unit, objNull] remoteExec ["doWatch", _unit];
            [_unit, ""] remoteExec ["switchMove", 0];
        };
    }, [_unit, _token], 8] call CBA_fnc_waitAndExecute;
};

private _heardIds = (_informant get "heard") apply { _x get "line" };
if (_lineId in _heardIds) exitWith {
    [_movesRefuse] call _fnc_gesture;
    [_informant get "depleted"] remoteExec ["hint", _player];
};

private _requires = _line get "requires";
if (_requires findIf { !(_x in _heardIds) } != -1) exitWith {
    [_movesListen] call _fnc_gesture;
    [_informant get "greeting"] remoteExec ["hint", _player];
};

private _classes = _line get "classes";
if (_classes isNotEqualTo [] && {!((toLower typeOf _player) in _classes)}) exitWith {
    private _refusal = _line get "refusal";
    if (_refusal isEqualTo "") then { _refusal = _informant get "refusal" };
    [_movesRefuse] call _fnc_gesture;
    [_refusal] remoteExec ["hint", _player];
};

// Finds one carried instance. Returns ["", ""] when the player has none. The command is how that instance is removed.
private _fnc_findItem = {
    params ["_buyer", "_wanted"];
    private _found = "";
    private _command = "";
    {
        private _list = _x select 0;
        private _cmd = _x select 1;
        private _idx = _list findIf { (toLower _x) == _wanted };
        if (_idx != -1) exitWith {
            _found = _list select _idx;
            _command = _cmd;
        };
    } forEach [
        [items _buyer, "removeItem"],
        [magazines _buyer, "removeMagazine"],
        [weapons _buyer, "removeWeapon"],
        [assignedItems _buyer, "assigned"]
    ];
    [_found, _command]
};

private _item = _line get "item";
private _found = "";
private _command = "";
if (_item isNotEqualTo "") then {
    ([_player, _item] call _fnc_findItem) params ["_foundItem", "_foundCommand"];
    _found = _foundItem;
    _command = _foundCommand;
};
if (_item isNotEqualTo "" && {_found isEqualTo ""}) exitWith {
    // A listed classname is asked for by the noun given with it. Anything else keeps the written demand.
    private _name = (_informant getOrDefault ["items", createHashMap]) getOrDefault [_item, ""];
    private _demand = if (_name isNotEqualTo "") then {
        format ["Bring me the %1.", _name]
    } else {
        private _written = _line get "demand";
        if (_written isEqualTo "") then { _informant get "demand" } else { _written }
    };
    [_movesRefuse] call _fnc_gesture;
    [_demand] remoteExec ["hint", _player];
};

// Claim before the removal so a second request for this line, queued behind this one, finds it spent.
private _tip = _line get "tip";
private _about = "";
private _tipGrid = "";
if (_tip isNotEqualTo []) then {
    _about = _tip get "about";
    _tipGrid = _tip get "grid";
};

private _hours = floor dayTime;
private _minutes = floor ((dayTime - _hours) * 60);
private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };

(_informant get "heard") pushBack createHashMapFromArray [
    ["line", _lineId],
    ["player", name _player],
    ["uid", getPlayerUID _player],
    ["group", groupId group _player],
    ["item", _item],
    ["about", _about],
    ["grid", _tipGrid],
    ["at", [
        ["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]],
        ["seconds", round time]
    ]]
];
_unit setVariable ["RW_kc_heard", (_informant get "heard") apply { _x get "line" }, true];

private _heardNow = (_informant get "heard") apply { _x get "line" };
private _unheard = (_informant get "lines") select { !((_x get "id") in _heardNow) };
if ((_informant get "lines") isNotEqualTo [] && {_unheard isEqualTo []}) then {
    _informant set ["status", "spent"];
};

if (_item isNotEqualTo "" && {_line get "consume"}) then {
    if (_command isEqualTo "assigned") then {
        [_player, _found] remoteExecCall ["unassignItem", _player];
        [_player, _found] remoteExecCall ["removeItem", _player];
    } else {
        [_player, _found] remoteExecCall [_command, _player];
    };
};

[_movesTalk] call _fnc_gesture;

private _reply = _line get "reply";
private _audience = if (_tip isEqualTo []) then { [_player] } else { units group _player };
{
    if (isPlayer _x && {alive _x}) then { [_reply] remoteExec ["hint", _x] };
} forEach _audience;

[_informant] call RW_fnc_kcReport;

if (_informant get "debug") then {
    diag_log format ["RW Kit Carson '%1': %2 bought line '%3' (item '%4', about '%5').", _informant get "id", name _player, _lineId, _item, _about];
};
