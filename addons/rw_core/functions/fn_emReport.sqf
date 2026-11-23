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

        // Pressure plates and tripwires are in nobody's clacker list. Their trigger is the one whose ammo they are.
        if (_trigger isEqualTo "" && {_magazine isNotEqualTo ""}) then {
            {
                if (getText (_x >> "ammo") == _ammo) exitWith { _trigger = configName _x };
            } forEach ("isClass _x" configClasses (configFile >> "CfgMagazines" >> _magazine >> "ACE_Triggers"));
        };

        if (_trigger != "Timer") then {
            private _pos = getPosATL _explosive;
            _rows pushBack [
                ["ammo", _ammo],
                ["magazine", _magazine],
                ["trigger", _trigger],
                ["pos", _pos],
                ["vectorDirUp", [vectorDir _explosive, vectorUp _explosive]],
                ["owner", _record get "owner"],
                ["detonator", _record get "detonator"],
                ["side", _record get "side"]
            ];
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
    ["munitions", _rows]
]] call RW_fnc_setResult;

if (RW_em_debug) then {
    ["emplaced", _markers] call RW_fnc_dbDraw;
};
