/*
    A resident's job. Server only.

    "dest" returns where he should go next as an ATL position. A field worker gets a random point in his field, a
    fisherman stands beside his object and faces it, and a wanderer picks a village within the wander range that a foot route can
    reach (his own included; RW_fnc_caPaths fills that in). "anim" plays the job's move where he stands. MOVE is
    turned off and the village tick re-applies the move, so he kneels into it and stays there. A wanderer has
    none. The caller turns MOVE back on before he walks.
*/
params [["_village", createHashMap, [createHashMap]], ["_resident", createHashMap, [createHashMap]], ["_mode", "", [""]]];

private _unit = _resident get "unit";
private _settings = _village get "settings";
private _job = _resident get "job";

if (_mode == "dest") exitWith {
    switch (_job) do {
        case "fieldWorker": {
            // A field across a Home Base's edge keeps its outside part: up to 10 draws for a point outside every base.
            private _field = (_settings get "fields") select (_resident get "workIndex");
            private _point = [];
            for "_try" from 1 to 10 do {
                _point = [_field, (random 1) - 0.5, (random 1) - 0.5] call RW_fnc_caRectPoint;
                if ([_point] call RW_fnc_hbOutside) exitWith {};
            };
            _point
        };
        case "fisherman": {
            private _spot = (_settings get "spots") select (_resident get "workIndex");
            // Beside the object, on land, so he is working on it rather than standing in the water.
            private _stand = _spot;
            for "_try" from 1 to 6 do {
                private _step = _spot getPos [2.5, random 360];
                if !(surfaceIsWater _step) exitWith { _stand = _step };
            };
            _resident set ["face", _spot];
            _stand
        };
        default {
            private _range = _settings get "wanderRange";
            private _own = _village get "id";
            private _reach = _village get "reachable";
            private _candidates = (missionNamespace getVariable ["RW_ca_villages", []]) select {
                ((_x get "centre") distance2D (_village get "centre")) <= _range && {
                    (_x get "id") == _own || {_reach getOrDefault [_x get "id", false]}
                }
            };
            private _target = if (_candidates isEqualTo []) then { _village } else { selectRandom _candidates };
            // The inner part of the radius, so he ends up among the houses and not on the edge of the village.
            // Up to 10 draws for a point outside every Home Base, else the village centre.
            private _point = _target get "centre";
            for "_try" from 1 to 10 do {
                private _draw = (_target get "centre") getPos [random (((_target get "settings") get "radius") * 0.6), random 360];
                if ([_draw] call RW_fnc_hbOutside) exitWith { _point = _draw };
            };
            _point
        };
    }
};

if (_mode == "anim") then {
    if (isNull _unit || {_job == "wanderer"}) exitWith {};
    private _anims = [_settings get "workAnimations", _settings get "fishingAnimations"] select (_job == "fisherman");
    if (_anims isEqualTo []) exitWith {};

    _unit disableAI "MOVE";
    doStop _unit;
    private _face = _resident getOrDefault ["face", []];
    if (_job == "fisherman" && {_face isEqualType []} && {count _face >= 2}) then {
        _unit setDir (_unit getDir _face);
    } else {
        _unit setDir random 360;
    };
    private _pose = selectRandom _anims;
    _resident set ["pose", _pose];
    _resident set ["posed", true];
    [_unit, _pose] remoteExec ["playMoveNow", 0, _unit];
};
