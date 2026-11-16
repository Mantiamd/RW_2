/*
    Reads and validates rw_import.txt from the mission folder, stores state, then runs instructions.
    The file is parsed as pure data and never executed.
*/
params [["_campaignId", "", [""]]];

// Mission-relative on purpose: fileExists does not resolve the absolute path from getMissionPath.
private _fileName = "rw_import.txt";

if (!fileExists _fileName) exitWith {
    [format ["Import file '%1' not found in mission folder.", _fileName]] call RW_fnc_warn;
};

private _import = [parseSimpleArray loadFile _fileName] call RW_fnc_pairsToHashMap;
if (isNil "_import") exitWith {
    [format ["Import file '%1' is not valid data.", _fileName]] call RW_fnc_warn;
};

private _header = [_import getOrDefault ["header", []]] call RW_fnc_pairsToHashMap;
if (isNil "_header") exitWith {
    ["Import header is missing or malformed."] call RW_fnc_warn;
};

private _type = _header getOrDefault ["type", ""];
private _fileCampaignId = _header getOrDefault ["campaignId", ""];
private _map = _header getOrDefault ["map", ""];
private _cycle = _header getOrDefault ["cycle", ""];
private _formatVersion = _header getOrDefault ["formatVersion", ""];

private _errors = [];
if !(_type isEqualTo "import") then {
    _errors pushBack format ["Header type is '%1', expected 'import'.", _type];
};
if !(_fileCampaignId isEqualTo _campaignId) then {
    _errors pushBack format ["Campaign ID is '%1', module expects '%2'.", _fileCampaignId, _campaignId];
};
if (!(_map isEqualType "") || {_map != worldName}) then {
    _errors pushBack format ["Map is '%1', current map is '%2'.", _map, worldName];
};
if !(_cycle isEqualType 0) then {
    _errors pushBack "Cycle number is missing.";
};
if !(_formatVersion isEqualTo RW_core_formatVersion) then {
    _errors pushBack format ["Format version is '%1', supported version is %2.", _formatVersion, RW_core_formatVersion];
};

// Applying state from a mismatched file would silently corrupt the campaign, so stop here.
if (_errors isNotEqualTo []) exitWith {
    { [_x] call RW_fnc_warn } forEach _errors;
};

RW_core_cycle = _cycle;

// Optional, so older import files still load. The export echoes both so the backend can tell which import a result
// belongs to, and a repeated paste of the same export from a later one.
private _fnc_headerText = {
    params ["_key"];
    private _value = _header getOrDefault [_key, ""];
    if !(_value isEqualType "") then {
        [format ["Import header '%1' must be text, so it is left empty.", _key]] call RW_fnc_warn;
        _value = "";
    };
    _value
};
RW_core_packageId = ["packageId"] call _fnc_headerText;
RW_core_missionId = ["missionId"] call _fnc_headerText;

RW_core_state = _import getOrDefault ["state", []];

private _settings = [_import getOrDefault ["settings", []]] call RW_fnc_pairsToHashMap;
if (isNil "_settings") then {
    ["Import settings section is malformed."] call RW_fnc_warn;
    _settings = createHashMap;
};
RW_core_settings = _settings;

private _instructions = _import getOrDefault ["instructions", []];
if !(_instructions isEqualType []) exitWith {
    ["Import instructions section is malformed."] call RW_fnc_warn;
};

private _handlers = missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap];
{
    private _instruction = [_x] call RW_fnc_pairsToHashMap;
    if (isNil "_instruction") then {
        [format ["Instruction %1 is malformed.", _forEachIndex + 1]] call RW_fnc_warn;
    } else {
        private _instructionType = _instruction getOrDefault ["type", ""];
        if (_instructionType in _handlers) then {
            [_instruction] call (_handlers get _instructionType);
        } else {
            [format ["Instruction type '%1' is not supported by this mission.", _instructionType]] call RW_fnc_warn;
        };
    };
} forEach _instructions;
