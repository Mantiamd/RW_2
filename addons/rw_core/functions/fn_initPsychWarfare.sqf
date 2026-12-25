/*
    Players report a Put into a container. The server and headless clients stamp each enemy and, once cards
    have crossed the threshold, write the reduced courage and commanding where the unit is local.

    postInit, not an import instruction: the module is mission-wide. The handlers have to exist on each
    machine that owns a unit or a player.
*/
if ((entities "RW_Core_PsychWarfare") isEqualTo []) exitWith {};
if (missionNamespace getVariable ["RW_py_init", false]) exitWith {};
RW_py_init = true;

if (hasInterface) then {
    // A respawn creates a new unit, so the init handler covers the next life as well as this one.
    ["CAManBase", "init", {
        params ["_unit"];
        if (!local _unit || {!isPlayer _unit}) exitWith {};
        if (_unit getVariable ["RW_py_put", false]) exitWith {};
        _unit setVariable ["RW_py_put", true];
        _unit addEventHandler ["Put", {
            params ["_unit", "_container", "_item"];
            if (isNull _container || {!(_item isEqualType "")}) exitWith {};
            // Called, not spawned: two rounds put in at once are counted one after the other.
            [_container, _item, _unit] remoteExecCall ["RW_fnc_pyPlant", 2];
        }];
    }, true, [], true] call CBA_fnc_addClassEventHandler;
};

// Mission AI is owned by the server or a headless client. A player's machine does not write its skills.
if (!hasInterface || {isServer}) then {
    // Deferred a frame so the unit is in its group before the side is read.
    ["CAManBase", "init", {
        [RW_fnc_pyTag, _this] call CBA_fnc_execNextFrame;
    }, true, [], true] call CBA_fnc_addClassEventHandler;

    ["CAManBase", "Local", {
        params ["_unit", "_isLocal"];
        if (!_isLocal) exitWith {};
        [_unit] call RW_fnc_pyTag;
    }] call CBA_fnc_addClassEventHandler;

    "RW_py_settings" addPublicVariableEventHandler {
        { [_x] call RW_fnc_pyTag } forEach allUnits;
    };

    // The module may have published settings before this handler existed. Tagging is safe to repeat.
    if (!isNil "RW_py_settings") then {
        { [_x] call RW_fnc_pyTag } forEach allUnits;
    };
};
