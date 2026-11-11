/*
    Client-side: enforces the gamma limit, terrain grid and view distance limits from Player Options.
*/
params [["_settings", createHashMap, [createHashMap]]];

if (_settings get "gammaEnabled") then {
    // SQF can't change gamma, so the screen stays black until the player lowers it.
    [{
        params ["_args"];
        _args params ["_max", "_blocked"];
        private _options = getVideoOptions;
        private _exceeds = ["gamma", "brightness", "ppBrightness"] findIf { (_options getOrDefault [_x, 0]) > _max } != -1;
        if (_exceeds isEqualTo _blocked) exitWith {};

        _args set [1, _exceeds];
        if (_exceeds) then {
            "RW_po_gamma" cutText [format ["Gamma and brightness cannot exceed %1 in this mission. Lower your video settings to continue.", _max], "BLACK", -1, true];
        } else {
            "RW_po_gamma" cutText ["", "BLACK IN"];
        };
    }, 5, [_settings get "gammaMax", false]] call CBA_fnc_addPerFrameHandler;
};

if (_settings get "terrainGridEnabled") then {
    setTerrainGrid (_settings get "terrainGrid");
    [{
        params ["_args"];
        _args params ["_grid"];
        if (getTerrainGrid != _grid) then { setTerrainGrid _grid };
    }, 2, [_settings get "terrainGrid"]] call CBA_fnc_addPerFrameHandler;
};

if (_settings get "viewDistanceEnabled") then {
    // Exemption is checked each tick because respawning can move the player into a different slot.
    private _fnc_enforce = {
        params ["_args"];
        _args params ["_maxView", "_maxObject", "_exempt"];
        if ((toLower typeOf player) in _exempt) exitWith {};
        if (viewDistance > _maxView) then { setViewDistance _maxView };
        if ((getObjectViewDistance select 0) > _maxObject) then { setObjectViewDistance _maxObject };
    };
    private _args = [_settings get "viewDistanceMax", _settings get "objectViewDistanceMax", _settings get "viewDistanceExempt"];
    [_args] call _fnc_enforce;
    [_fnc_enforce, 30, _args] call CBA_fnc_addPerFrameHandler;
};
