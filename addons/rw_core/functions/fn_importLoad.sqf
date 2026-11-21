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

// parseSimpleArray returns [] for text it cannot parse, and [] would pass as an empty hashmap below, so
// without this check a typo shows up only as misleading header warnings. A real import is never empty.
private _parsed = parseSimpleArray loadFile _fileName;
if (isNil "_parsed" || {_parsed isEqualTo []}) exitWith {
    [format ["Import file '%1' is empty or is not valid array text. Look for a ';' between elements or a missing ',' or an unclosed bracket or quote.", _fileName]] call RW_fnc_warn;
};

private _import = [_parsed] call RW_fnc_pairsToHashMap;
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

// Home Base has to exist before an HVT or POW, which refuses to spawn when none is registered.
private _bases = [];
private _rest = [];
{
    private _parsed = [_x] call RW_fnc_pairsToHashMap;
    if (!isNil "_parsed" && {(_parsed getOrDefault ["type", ""]) isEqualTo "homeBase"}) then {
        _bases pushBack _x;
    } else {
        _rest pushBack _x;
    };
} forEach _instructions;
_instructions = _bases + _rest;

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
