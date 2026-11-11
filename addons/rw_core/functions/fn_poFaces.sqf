/*
    Client-side: gives players in listed unit classes a face from the forced face list, and re-checks periodically
    because other systems (identities, arsenal) can change it back.
*/
params [["_settings", createHashMap, [createHashMap]]];

if !(_settings get "forcedFacesEnabled") exitWith {};
if ((_settings get "forcedFaceUnits") isEqualTo [] || {(_settings get "forcedFaces") isEqualTo []}) exitWith {};

private _apply = {
    params ["_unit"];
    private _settings = RW_playerOptions_settings;
    if !((toLower typeOf _unit) in (_settings get "forcedFaceUnits")) exitWith {};

    private _faces = _settings get "forcedFaces";
    if ((toLower face _unit) in _faces) exitWith {};

    // setFace only affects the machine it runs on. Using the unit as the JIP key replaces its previous
    // queued face instead of stacking them, and drops the entry when the unit is deleted.
    [_unit, selectRandom _faces] remoteExec ["setFace", 0, _unit];
};

[player] call _apply;
player addEventHandler ["Respawn", _apply];

[{
    params ["_args"];
    [player] call (_args select 0);
}, _settings get "faceCheckInterval", [_apply]] call CBA_fnc_addPerFrameHandler;
