/*
    postInit, not an import instruction: the module is mission-wide. Each player asks the server to link their
    munitions once the unit exists, and gets an ACE action to connect a recorded munition nearby. The server
    decides what belongs to whom. The client never sends an owner or a munition.
*/
if ((entities "RW_Core_EmplacedMunitions") isEqualTo []) exitWith {};
if (missionNamespace getVariable ["RW_em_init", false]) exitWith {};
RW_em_init = true;

if (!hasInterface) exitWith {};

// Asks after Player Persistence has asked for the loadout, so the clacker is usually back already. The link
// itself still waits for the detonator. A respawn asks again because the new unit has an empty clacker list.
["CAManBase", "init", {
    params ["_unit"];
    if (!local _unit || {!isPlayer _unit} || {_unit isKindOf "HeadlessClient_F"}) exitWith {};
    if (_unit getVariable ["RW_em_watched", false]) exitWith {};
    _unit setVariable ["RW_em_watched", true];

    [{
        params ["_unit"];
        if (isNull _unit || {!alive _unit} || {!local _unit} || {!isPlayer _unit}) exitWith {};
        [_unit] remoteExec ["RW_fnc_emRequest", 2];
    }, [_unit], 5] call CBA_fnc_waitAndExecute;
}, true, [], true] call CBA_fnc_addClassEventHandler;

// Added to the class rather than the player so the entry survives respawn.
private _connect = ["RW_emConnect", "Connect emplaced explosive", "", {
    params ["", "_player"];
    private _found = [_player] call RW_fnc_emConnectable;
    if (_found isEqualTo []) exitWith {};
    _found params ["_explosive", "_detonator"];
    [_player, _explosive, _detonator] call ace_explosives_fnc_connectExplosive;
}, {
    params ["", "_player"];
    ([_player] call RW_fnc_emConnectable) isNotEqualTo []
}] call ace_interact_menu_fnc_createAction;
["CAManBase", 1, ["ACE_SelfActions"], _connect, true] call ace_interact_menu_fnc_addActionToClass;
