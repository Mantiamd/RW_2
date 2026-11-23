/*
    True when Ignore Aircraft leaves a group alone: the group is marked RW_ia_exempt, one of its units or the vehicle
    a unit is in has an exempt classname, or a unit crews a gun Smarter AA manages. One anti-aircraft man exempts
    his whole group, because ignoring is set per group.
*/
params ["_group"];

if (_group getVariable ["RW_ia_exempt", false]) exitWith { true };

// Lower case, as RW_fnc_readSettings returns every list.
private _classes = RW_ia_settings get "exemptClassnames";
private _aaGuns = missionNamespace getVariable ["RW_aa_guns", []];

((units _group) findIf {
    ((toLower typeOf _x) in _classes) || {
        private _vehicle = objectParent _x;
        !isNull _vehicle && {((toLower typeOf _vehicle) in _classes) || {_vehicle in _aaGuns}}
    }
}) != -1
