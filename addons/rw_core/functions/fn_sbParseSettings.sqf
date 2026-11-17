/*
    Builds one STABO module from an Eden module (object) or an import instruction (hashmap). Returns nil, after
    warning, when no helicopter remains. Eden uses synced helicopters. The import names them with vehicles, and
    those names are not lowercased because Eden object names are case sensitive.

    Detach distance is never shorter than attach distance, and break distance is never shorter than the rope,
    so clipping in at the edge does not immediately unhook and flying the rope out does not break it short.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["STABO '%1'", _id];

// [key, Eden variable, default]. vehicles is resolved below and is not a readSettings list.
private _spec = [
    ["debug", "Debug", false],
    ["anchorClass", "AnchorClass", "vn_b_vest_anzac_07"],
    ["ropeLength", "RopeLength", 10],
    ["breakDistance", "BreakDistance", 15],
    ["minHeight", "MinHeight", 3],
    ["maxHeight", "MaxHeight", 35],
    ["searchRadius", "SearchRadius", 50],
    ["attachDistance", "AttachDistance", 6],
    ["detachDistance", "DetachDistance", 8],
    ["maxAttachments", "MaxAttachments", 8],
    ["groundRadius", "GroundRadius", 50],
    ["groundMinHeight", "GroundMinHeight", 5],
    ["groundMaxHeight", "GroundMaxHeight", 50],
    ["hoistTime", "HoistTime", 20],
    ["releaseHeight", "ReleaseHeight", 8]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

private _rope = _settings get "ropeLength";
if (_rope < 5) then {
    [format ["%1 rope length is below 5, so 5 is used.", _label]] call RW_fnc_warn;
    _rope = 5;
};
_settings set ["ropeLength", _rope];

private _break = _settings get "breakDistance";
if (_break < _rope) then {
    [format ["%1 break distance is shorter than the rope, so %2 is used.", _label, _rope]] call RW_fnc_warn;
    _break = _rope;
};
_settings set ["breakDistance", _break];

private _minH = _settings get "minHeight";
if (_minH < 0) then {
    [format ["%1 minimum altitude is below 0, so 0 is used.", _label]] call RW_fnc_warn;
    _minH = 0;
};
_settings set ["minHeight", _minH];

private _maxH = _settings get "maxHeight";
if (_maxH <= _minH) then {
    _maxH = _minH + 1;
    [format ["%1 maximum altitude is not above the minimum, so %2 is used.", _label, _maxH]] call RW_fnc_warn;
};
_settings set ["maxHeight", _maxH];

private _attach = _settings get "attachDistance";
if (_attach < 1) then {
    [format ["%1 attach distance is below 1, so 1 is used.", _label]] call RW_fnc_warn;
    _attach = 1;
};
_settings set ["attachDistance", _attach];

private _detach = _settings get "detachDistance";
if (_detach < _attach) then {
    [format ["%1 detach distance is shorter than the attach distance, so %2 is used.", _label, _attach]] call RW_fnc_warn;
    _detach = _attach;
};
_settings set ["detachDistance", _detach];

private _maxN = round (_settings get "maxAttachments");
if (_maxN < 1) then {
    [format ["%1 max attachments is below 1, so 1 is used.", _label]] call RW_fnc_warn;
    _maxN = 1;
};
_settings set ["maxAttachments", _maxN];

private _search = _settings get "searchRadius";
if (_search < 1) then {
    [format ["%1 search radius is below 1, so 1 is used.", _label]] call RW_fnc_warn;
    _search = 1;
};
_settings set ["searchRadius", _search];

private _groundR = _settings get "groundRadius";
if (_groundR < 1) then {
    [format ["%1 ground radius is below 1, so 1 is used.", _label]] call RW_fnc_warn;
    _groundR = 1;
};
_settings set ["groundRadius", _groundR];

private _groundMin = _settings get "groundMinHeight";
if (_groundMin < 0) then {
    [format ["%1 minimum height above the player is below 0, so 0 is used.", _label]] call RW_fnc_warn;
    _groundMin = 0;
};
_settings set ["groundMinHeight", _groundMin];

private _groundMax = _settings get "groundMaxHeight";
if (_groundMax <= _groundMin) then {
    _groundMax = _groundMin + 1;
    [format ["%1 ground request altitude band is reversed, so the maximum is %2.", _label, _groundMax]] call RW_fnc_warn;
};
_settings set ["groundMaxHeight", _groundMax];

private _hoist = _settings get "hoistTime";
if (_hoist < 5) then {
    [format ["%1 hoist time is below 5, so 5 is used.", _label]] call RW_fnc_warn;
    _hoist = 5;
};
_settings set ["hoistTime", _hoist];

private _release = _settings get "releaseHeight";
if (_release < 1) then {
    [format ["%1 release height is below 1, so 1 is used.", _label]] call RW_fnc_warn;
    _release = 1;
};
_settings set ["releaseHeight", _release];

// A vest is an item, not a vehicle. The drop places an item in a holder; anything unknown still uses the sandbag.
private _anchor = _settings get "anchorClass";
if !(isClass (configFile >> "CfgVehicles" >> _anchor) || {isClass (configFile >> "CfgWeapons" >> _anchor)}) then {
    [format ["%1 anchor '%2' is not a vehicle or an item, so the sandbag is used.", _label, _anchor]] call RW_fnc_warn;
    _anchor = "vn_prop_sandbag_01";
};
_settings set ["anchorClass", _anchor];

// The helper is itself a helicopter, so it must not be treated as one a crew can fly.
private _fnc_heli = {
    params ["_object"];
    _object isEqualType objNull && {!isNull _object} && {_object isKindOf "Helicopter"} && {typeOf _object != "RW_sb_Helper"}
};

private _vehicles = [];
private _vehiclesOk = true;
if (_source isEqualType objNull) then {
    {
        if ([_x] call _fnc_heli) then {
            if !(_x in _vehicles) then { _vehicles pushBack _x };
        } else {
            if !(_x isKindOf "Logic") then {
                [format ["%1 ignored a synced object because it is not a helicopter.", _label]] call RW_fnc_warn;
            };
        };
    } forEach (synchronizedObjects _source);
} else {
    private _raw = _source getOrDefault ["vehicles", []];
    private _names = [];
    if (_raw isEqualType "") then {
        private _separators = ", " + toString [9, 10, 13];
        _names = ((_raw splitString _separators) apply { _x trim [" ", 0] }) select { _x isNotEqualTo "" };
    } else {
        if (_raw isEqualType []) then {
            {
                if (_x isEqualType "") then {
                    private _name = _x trim [" ", 0];
                    if (_name isNotEqualTo "") then { _names pushBack _name };
                } else {
                    [format ["%1 ignored a vehicle entry because it is not an object name.", _label]] call RW_fnc_warn;
                };
            } forEach _raw;
        } else {
            [format ["%1 vehicles must be object names, so it was skipped.", _label]] call RW_fnc_warn;
            _vehiclesOk = false;
        };
    };
    if (_vehiclesOk) then {
        {
            private _found = missionNamespace getVariable [_x, objNull];
            if ([_found] call _fnc_heli) then {
                if !(_found in _vehicles) then { _vehicles pushBack _found };
            } else {
                if (isNull _found) then {
                    [format ["%1 vehicle '%2' was not found, so it was ignored.", _label, _x]] call RW_fnc_warn;
                } else {
                    [format ["%1 vehicle '%2' is not a helicopter, so it was ignored.", _label, _x]] call RW_fnc_warn;
                };
            };
        } forEach _names;
    };
};

if (!_vehiclesOk) exitWith { nil };
if (_vehicles isEqualTo []) exitWith {
    [format ["%1 has no helicopters, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

_settings set ["vehicles", _vehicles];
_settings
