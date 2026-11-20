/*
    Starts the vanilla fire and smoke modules on the first wreck in the composition. Server only.

    Creating the module does not run it, so this calls BIS_fnc_moduleEffectsEmitterCreator, which is the module's own
    function. It builds the particle source where it runs and sends the effect setup to every machine, including
    players who join later. A module created in script has none of the Eden attribute values, and the effect
    functions fall back to numbers that are not those defaults, so each attribute's default is copied on first.
    The fire's Eden default already damages: anything within a quarter metre of the flames, including the wreck.
*/
params [["_objective", createHashMap, [createHashMap]], ["_objects", [], [[]]], ["_wreckIndex", -1, [0]]];

if (!isServer) exitWith {};

private _wreck = _objects param [_wreckIndex, objNull];
if (_wreckIndex < 0 || {isNull _wreck}) exitWith {
    [format ["Brightlight '%1' composition has no wreck, so it has no fire or smoke.", _objective get "id"]] call RW_fnc_warn;
};

// One logic group for both modules. It stays for the mission, the same as modules placed in Eden.
private _group = createGroup [sideLogic, true];

private _fnc_start = {
    params ["_class"];
    private _logic = _group createUnit [_class, getPosATL _wreck, [], 0, "NONE"];
    _logic attachTo [_wreck, [0, 0, 0]];

    {
        private _name = configName _x;
        private _type = toUpper getText (_x >> "typeName");
        if (_type isEqualTo "") then { continue };
        private _text = getText (_x >> "defaultValue");
        private _value = if (_text isEqualTo "") then { getNumber (_x >> "defaultValue") } else { parseNumber _text };
        if (_type isEqualTo "BOOL") then { _value = _value > 0 };
        // Broadcast, because the effect setup runs on every machine and reads these there.
        _logic setVariable [_name, _value, true];
    } forEach configProperties [configFile >> "CfgVehicles" >> _class >> "Arguments", "isClass _x", true];

    // The public variables need a moment to reach the other machines before the effect setup reads them.
    [{
        params ["_logic"];
        if (isNull _logic) exitWith {};
        [_logic] call BIS_fnc_moduleEffectsEmitterCreator;
    }, [_logic], 1] call CBA_fnc_waitAndExecute;
};

{ [_x] call _fnc_start } forEach ["ModuleEffectsFire_F", "ModuleEffectsSmoke_F"];

if ("debugDraw" in _objective) then {
    diag_log format ["RW Brightlight '%1': fire and smoke on the wreck.", _objective get "id"];
};
