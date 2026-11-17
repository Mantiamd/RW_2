/*
    Opens the Soil Sample site _id for collecting on this machine, or closes it when _site is empty. _site is
    [position, radius, empty can class, full can class, collect seconds]. The first call adds the "Collect Soil
    Sample" ACE self-action, which shows while the player is on foot inside an open site carrying its empty can.
    Runs on each player machine, including players who join later; sent by RW_fnc_ssCreate and RW_fnc_ssTurnIn.
*/
params [["_id", "", [""]], ["_site", [], [[]]]];

if (!hasInterface) exitWith {};

if (isNil "RW_soilSample_sites") then {
    RW_soilSample_sites = createHashMap;

    // Returns the ID of the open site the player can sample at, or "".
    RW_soilSample_fnc_siteAt = {
        params ["_player"];
        private _magazines = magazines _player;
        private _found = "";
        {
            _y params ["_pos", "_radius", "_emptyClass"];
            if (_player distance2D _pos <= _radius && {_magazines findIf { _x == _emptyClass } != -1}) exitWith {
                _found = _x;
            };
        } forEach RW_soilSample_sites;
        _found
    };

    // Added to the class rather than the player so the action survives respawn.
    private _action = ["RW_soilSampleCollect", "Collect Soil Sample", "\a3\ui_f\data\igui\cfg\simpletasks\types\search_ca.paa", {
        params ["", "_player"];
        [_player, [_player] call RW_soilSample_fnc_siteAt] call RW_fnc_ssCollect;
    }, {
        params ["", "_player"];
        isNull objectParent _player && {([_player] call RW_soilSample_fnc_siteAt) isNotEqualTo ""}
    }] call ace_interact_menu_fnc_createAction;
    ["CAManBase", 1, ["ACE_SelfActions"], _action, true] call ace_interact_menu_fnc_addActionToClass;
};

if (_site isEqualTo []) then {
    RW_soilSample_sites deleteAt _id;
} else {
    RW_soilSample_sites set [_id, _site];
};
