/*
    Players report a Put into a container. The server and headless clients roll each enemy once and arm a
    sabotaged unit where it is local, including after a change of owner.

    postInit, not an import instruction: the module is mission-wide. The handlers have to exist on each
    machine that owns a unit or a player.
*/
if ((entities "RW_Core_EldestSon") isEqualTo []) exitWith {};
if (missionNamespace getVariable ["RW_es_init", false]) exitWith {};
RW_es_init = true;

if (hasInterface) then {
    // A respawn creates a new unit, so the init handler covers the next life as well as this one.
    ["CAManBase", "init", {
        params ["_unit"];
        if (!local _unit || {!isPlayer _unit}) exitWith {};
        if (_unit getVariable ["RW_es_put", false]) exitWith {};
        _unit setVariable ["RW_es_put", true];
        _unit addEventHandler ["Put", {
            params ["_unit", "_container", "_item"];
            if (isNull _container || {!(_item isEqualType "")}) exitWith {};
            // Called, not spawned: two rounds put in at once are counted one after the other.
            [_container, _item, _unit] remoteExecCall ["RW_fnc_esPlant", 2];
        }];
    }, true, [], true] call CBA_fnc_addClassEventHandler;
};

// Mission AI is owned by the server or a headless client. A player's machine does not roll it.
if (!hasInterface || {isServer}) then {
    // Deferred a frame so the unit is in its group before the side is read.
    ["CAManBase", "init", {
        [RW_fnc_esTag, _this] call CBA_fnc_execNextFrame;
    }, true, [], true] call CBA_fnc_addClassEventHandler;

    ["CAManBase", "Local", {
        params ["_unit", "_isLocal"];
        if (!_isLocal) exitWith {};
        if (_unit getVariable ["RW_ac_crew", false]) exitWith {};
        [_unit] call RW_fnc_esTag;
    }] call CBA_fnc_addClassEventHandler;

    // A new chance must not reroll anyone already rolled. esTag rearms them and leaves the roll alone.
    "RW_es_settings" addPublicVariableEventHandler {
        { [_x] call RW_fnc_esTag } forEach allUnits;
    };
};
