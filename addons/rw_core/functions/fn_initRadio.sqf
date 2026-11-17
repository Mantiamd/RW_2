/*
    Client init for Radio. Waits for the settings the server publishes, then listens to the local player's
    ACRE calls and adds the battery actions.

    postInit, not an import instruction: the module is mission-wide, and each player has to register the
    listeners on their own machine. A second run is ignored so JIP does not add them twice.
*/
if (!hasInterface) exitWith {};
if (missionNamespace getVariable ["RW_rd_client", false]) exitWith {};
if ((entities "RW_Core_Radio") isEqualTo []) exitWith {};
RW_rd_client = true;

[{ !isNil "RW_rd_settings" && {!isNull player} }, {
    if (isNil "acre_api_fnc_getCurrentRadioList") exitWith {
        diag_log "RW Radio: ACRE is not available on this client, so the listeners are off.";
    };

    ["acre_startedSpeaking", {
        params ["_unit", "_onRadio", "_radioId"];
        if !(_unit isEqualTo player) exitWith {};
        if (!_onRadio || {_radioId isEqualTo ""}) exitWith {};
        if (isNil "RW_rd_settings" || {isNil "acre_api_fnc_getBaseRadio"}) exitWith {};

        private _groupName = toLower groupId group _unit;
        if ((RW_rd_settings get "exemptGroups") findIf { _groupName find _x >= 0 } != -1) exitWith {};

        private _settings = RW_rd_settings;
        private _class = toLower ([_radioId] call acre_api_fnc_getBaseRadio);
        private _team = _class in (_settings get "teamRadios");
        if (!_team && {!(_class in (_settings get "survivalRadios"))}) exitWith {};

        // Handler scope, not the then block: a dead battery must not be reported as a call.
        private _dead = false;
        if (_team && {_settings get "enableBattery"}) then {
            private _level = (missionNamespace getVariable ["RW_rd_batteries", createHashMap]) getOrDefault [_radioId, _settings get "batteryCapacity"];
            _dead = _level <= 0;
        };
        if (_dead) exitWith {
            if (!isNil "acre_sys_data_fnc_dataEvent") then {
                [_radioId, "setOnOffState", 0] call acre_sys_data_fnc_dataEvent;
            };
            hint "Radio battery depleted";
        };

        [_radioId, _class, player] remoteExec ["RW_fnc_rdStart", 2];
        player setVariable ["RW_rd_radio", _radioId];

        if (_settings get "debug") then {
            diag_log format ["RW Radio: %1 started on %2.", name player, _class];
        };
    }] call CBA_fnc_addEventHandler;

    ["acre_stoppedSpeaking", {
        params ["_unit"];
        if !(_unit isEqualTo player) exitWith {};
        private _radioId = player getVariable ["RW_rd_radio", ""];
        player setVariable ["RW_rd_radio", ""];
        if (_radioId isEqualTo "" || {isNil "RW_rd_settings"} || {isNil "acre_api_fnc_getBaseRadio"}) exitWith {};

        private _groupName = toLower groupId group _unit;
        if ((RW_rd_settings get "exemptGroups") findIf { _groupName find _x >= 0 } != -1) exitWith {};

        private _class = toLower ([_radioId] call acre_api_fnc_getBaseRadio);
        [_radioId, _class, player] remoteExec ["RW_fnc_rdStop", 2];
    }] call CBA_fnc_addEventHandler;

    private _category = [
        "RW_rd",
        "Radio battery",
        "\a3\Modules_F_Curator\Data\iconLightning_ca.paa",
        {},
        {
            if (isNil "RW_rd_settings" || {!(RW_rd_settings get "enableBattery")}) exitWith { false };
            private _groupName = toLower groupId group _player;
            (RW_rd_settings get "exemptGroups") findIf { _groupName find _x >= 0 } == -1
        }
    ] call ace_interact_menu_fnc_createAction;
    ["CAManBase", 1, ["ACE_SelfActions"], _category, true] call ace_interact_menu_fnc_addActionToClass;

    private _check = [
        "RW_rd_check",
        "Check battery",
        "\a3\Modules_F_Curator\Data\iconLightning_ca.paa",
        {
            params ["", "_player"];
            private _settings = RW_rd_settings;
            private _capacity = _settings get "batteryCapacity";
            private _levels = missionNamespace getVariable ["RW_rd_batteries", createHashMap];
            private _text = "";
            {
                private _class = toLower ([_x] call acre_api_fnc_getBaseRadio);
                if (_class in (_settings get "teamRadios")) then {
                    private _percent = round (((_levels getOrDefault [_x, _capacity]) / _capacity) * 100);
                    private _bars = "[-----]";
                    private _status = "Empty";
                    if (_percent > 80) then { _bars = "[#####]"; _status = "Full" };
                    if (_percent > 60 && {_percent <= 80}) then { _bars = "[####-]"; _status = "High" };
                    if (_percent > 40 && {_percent <= 60}) then { _bars = "[###--]"; _status = "Medium" };
                    if (_percent > 20 && {_percent <= 40}) then { _bars = "[##---]"; _status = "Low" };
                    if (_percent > 0 && {_percent <= 20}) then { _bars = "[#----]"; _status = "Critical" };
                    private _name = getText (configFile >> "CfgWeapons" >> _class >> "displayName");
                    if (_name isEqualTo "") then { _name = _class };
                    if (_text isNotEqualTo "") then { _text = _text + endl + endl };
                    _text = _text + format ["%1%2%3: %4%2Battery: %5%6", _name, endl, _status, _bars, _percent, "%"];
                };
            } forEach ([] call acre_api_fnc_getCurrentRadioList);
            hint (["No tracked radios found", _text] select (_text isNotEqualTo ""));
        },
        {
            params ["", "_player"];
            if (isNil "RW_rd_settings") exitWith { false };
            private _radios = [] call acre_api_fnc_getCurrentRadioList;
            _radios findIf { (toLower ([_x] call acre_api_fnc_getBaseRadio)) in (RW_rd_settings get "teamRadios") } != -1
        }
    ] call ace_interact_menu_fnc_createAction;
    ["CAManBase", 1, ["ACE_SelfActions", "RW_rd"], _check, true] call ace_interact_menu_fnc_addActionToClass;

    private _replace = [
        "RW_rd_replace",
        "Replace battery",
        "\a3\Modules_F_Curator\Data\iconLightning_ca.paa",
        {
            params ["", "_player"];
            private _settings = RW_rd_settings;
            private _owned = items _player;
            private _have = "";
            {
                private _item = _x;
                private _index = _owned findIf { toLower _x == _item };
                if (_index != -1) exitWith { _have = _owned select _index };
            } forEach (_settings get "batteryItems");
            if (_have isEqualTo "") exitWith { hint "No battery available" };

            private _capacity = _settings get "batteryCapacity";
            private _levels = missionNamespace getVariable ["RW_rd_batteries", createHashMap];
            private _radioId = "";
            {
                private _class = toLower ([_x] call acre_api_fnc_getBaseRadio);
                if (_class in (_settings get "teamRadios") && {(_levels getOrDefault [_x, _capacity]) < _capacity}) exitWith {
                    _radioId = _x;
                };
            } forEach ([] call acre_api_fnc_getCurrentRadioList);
            if (_radioId isEqualTo "") exitWith { hint "All radios have full batteries" };

            _player removeItem _have;
            [_radioId, _capacity, true] remoteExec ["RW_fnc_rdSetBattery", 2];
            if (!isNil "acre_sys_data_fnc_dataEvent") then {
                [_radioId, "setOnOffState", 1] call acre_sys_data_fnc_dataEvent;
            };
            private _class = toLower ([_radioId] call acre_api_fnc_getBaseRadio);
            private _name = getText (configFile >> "CfgWeapons" >> _class >> "displayName");
            if (_name isEqualTo "") then { _name = _class };
            hint format ["%1 battery replaced", _name];
        },
        {
            params ["", "_player"];
            if (isNil "RW_rd_settings" || {!(RW_rd_settings get "enableBattery")}) exitWith { false };
            private _settings = RW_rd_settings;
            private _owned = (items _player) apply { toLower _x };
            if ((_settings get "batteryItems") findIf { _x in _owned } == -1) exitWith { false };
            private _capacity = _settings get "batteryCapacity";
            private _levels = missionNamespace getVariable ["RW_rd_batteries", createHashMap];
            private _radios = [] call acre_api_fnc_getCurrentRadioList;
            _radios findIf {
                private _class = toLower ([_x] call acre_api_fnc_getBaseRadio);
                _class in (_settings get "teamRadios") && {(_levels getOrDefault [_x, _capacity]) < _capacity}
            } != -1
        }
    ] call ace_interact_menu_fnc_createAction;
    ["CAManBase", 1, ["ACE_SelfActions", "RW_rd"], _replace, true] call ace_interact_menu_fnc_addActionToClass;
}] call CBA_fnc_waitUntilAndExecute;
