/*
    Writes courage and commanding on one unit, where that unit is local. setSkill does not follow a change of owner.

    The baseline is the AI Tweaks profile value when that profile sets the skill. Otherwise it is the unit's
    own skill, captured once, before any reduction. Multiplying the skill already on the unit would compound
    on the next card.
*/
params [["_unit", objNull, [objNull]]];

if (isNull _unit || {!local _unit} || {!alive _unit} || {isPlayer _unit}) exitWith {};
if (_unit getVariable ["RW_ac_crew", false]) exitWith {};

private _settings = missionNamespace getVariable "RW_py_settings";
if (isNil "_settings") exitWith {};

private _target = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "side"));
if !((side group _unit) isEqualTo _target) exitWith {};

private _factor = [_target] call RW_fnc_pySkillFactor;
if (_factor >= 1) exitWith {};

private _skills = createHashMap;
private _sideProfiles = (missionNamespace getVariable ["RW_aiTweaks_profiles", createHashMap]) get _target;
if (!isNil "_sideProfiles") then {
    private _byClass = _sideProfiles getOrDefault ["byClass", createHashMap];
    private _profile = _byClass getOrDefault [toLower typeOf _unit, _sideProfiles get "default"];
    if (!isNil "_profile" && {_profile isEqualType createHashMap}) then {
        _skills = _profile getOrDefault ["skills", createHashMap];
    };
};

{
    private _base = if (_x in _skills) then {
        _skills get _x
    } else {
        // Local only. The next owner captures its own baseline if this one never did.
        private _key = "RW_py_base_" + _x;
        private _stored = _unit getVariable [_key, -1];
        if (_stored < 0) then {
            _stored = _unit skill _x;
            _unit setVariable [_key, _stored];
        };
        _stored
    };
    _unit setSkill [_x, _base * _factor];
} forEach ["courage", "commanding"];
