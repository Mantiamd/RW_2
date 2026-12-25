/*
    Records every munition still in place under the fixed ID "emplaced". Called when one is placed or restored,
    and again from the export after the clacker lists have been read. A munition that went off or was defused is
    gone and is left out, and so is a timer. Rows are sorted so two exports of the same session come out in the
    same order. With debug on, each munition is drawn as a debug map marker.
*/
if (!isServer) exitWith {};
if (isNil "RW_em_tracked") exitWith {};

private _rows = [];
private _markers = [];
{
    _x params ["_explosive", "_record"];
    if (!isNull _explosive && {alive _explosive} && {!(_explosive getVariable ["RW_em_timer", false])}) then {
        private _ammo = typeOf _explosive;
        private _magazine = _record get "magazine";
        private _trigger = _record get "trigger";

        if (_magazine isEqualTo "") then {
            _magazine = [_ammo] call RW_fnc_emMagazine;
            _record set ["magazine", _magazine];
        };

        // Pressure plates and tripwires are in nobody's clacker list. Their trigger is the one whose ammo they are:
        // a trigger that names its own ammo, or else the only trigger with none when the magazine's ammo is theirs.
        // A claymore off every clacker list (Command or MK16) stays unknown.
        if (_trigger isEqualTo "" && {_magazine isNotEqualTo ""}) then {
            private _magConfig = configFile >> "CfgMagazines" >> _magazine;
            private _triggers = "isClass _x" configClasses (_magConfig >> "ACE_Triggers");
            private _exact = _triggers select { getText (_x >> "ammo") == _ammo };
            private _plain = _triggers select { getText (_x >> "ammo") isEqualTo "" };
            if (_exact isNotEqualTo []) then {
                _trigger = configName (_exact select 0);
            } else {
                if (count _plain == 1 && {getText (_magConfig >> "ammo") == _ammo}) then { _trigger = configName (_plain select 0) };
            };
        };

        if (_trigger != "Timer") then {
            private _pos = getPosATL _explosive;
            // Class and position first, to sort by: sort does not look inside the row's own [key, value] pairs.
            _rows pushBack [_ammo, _pos select 0, _pos select 1, _pos select 2, [
                ["ammo", _ammo],
                ["magazine", _magazine],
                ["trigger", _trigger],
                ["pos", _pos],
                ["vectorDirUp", [vectorDir _explosive, vectorUp _explosive]],
                ["owner", _record get "owner"],
                ["detonator", _record get "detonator"],
                ["side", _record get "side"]
            ]];
            if (RW_em_debug) then {
                private _text = [_trigger, "unknown trigger"] select (_trigger isEqualTo "");
                if ((_record get "owner") isNotEqualTo "") then { _text = _text + " " + (_record get "owner") };
                _markers pushBack ["icon", _pos, "mil_triangle", "ColorOrange", _text, getDir _explosive, 0.5];
            };
        };
    };
} forEach RW_em_tracked;
_rows sort true;

["emplaced", [
    ["type", "emplacedMunitions"],
    ["munitions", _rows apply { _x select 4 }]
]] call RW_fnc_setResult;

if (RW_em_debug) then {
    ["emplaced", _markers] call RW_fnc_dbDraw;
};
