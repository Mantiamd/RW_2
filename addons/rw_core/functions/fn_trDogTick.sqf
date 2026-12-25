/*
    One second of a tracker dog's behaviour, run as a CBA per-frame handler by RW_fnc_trDog. Server only.
    - An enemy on foot within the day or night detection range: the dog barks (every 10 s), puts the trackers
      into COMBAT and watches the enemy. Within the harassment range it runs at the enemy and snarls.
    - Otherwise it barks now and then while an enemy player is within 300 m, so players hear the hunt closing,
      and heels in front of the first living tracker.
    The handler removes itself when the dog dies. A dog that outlives its trackers stays where it is.
*/
params ["_args", "_handle"];
_args params ["_dog", "_group", "_settings"];

if (!alive _dog) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };

private _enemySide = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
private _handlers = (units _group) select { alive _x };
private _range = [_settings get "dogDetectNight", _settings get "dogDetectDay"] select (sunOrMoon > 0.5);
private _height = _settings get "triggerHeight";

private _enemies = (_dog nearEntities [["CAManBase"], _range]) select {
    alive _x
    && {(side group _x) isEqualTo _enemySide}
    && {((ASLToAGL getPosASL _x) select 2) <= _height}
    && {!(_x getVariable ["RW_signalTarget", false])}
    && {!(_x getVariable ["RW_cd_disguised", false])}
};

private _fnc_anim = {
    if ((_dog getVariable ["RW_tracker_anim", ""]) != _this) then {
        _dog playMove _this;
        _dog setVariable ["RW_tracker_anim", _this];
    };
};

if (_enemies isNotEqualTo []) then {
    private _enemy = ([_enemies, [], { _x distance _dog }] call BIS_fnc_sortBy) select 0;
    private _sinceBark = time - (_dog getVariable ["RW_tracker_lastBark", -999]);

    if (_sinceBark > 10) then {
        [_dog, ["bark1", "bark2", "barkmean1", "barkmean2", "barkmean3", "dog_growl_vicious"]] call RW_fnc_trSound;
        _dog setVariable ["RW_tracker_lastBark", time];
        if (_handlers isNotEqualTo []) then { _group setBehaviour "COMBAT" };
    };
    _dog doWatch _enemy;

    if (_dog distance _enemy <= (_settings get "dogHarassRange")) then {
        _dog doMove (_enemy getPos [1.5, _enemy getDir _dog]);
        if (_sinceBark > 5) then {
            [_dog, ["dog_growl_vicious", "barkmean1", "barkmean2", "barkmean3"]] call RW_fnc_trSound;
            _dog setVariable ["RW_tracker_lastBark", time];
        };
        "Dog_Sprint" call _fnc_anim;
    };
} else {
    if (time - (_dog getVariable ["RW_tracker_lastAmbient", -999]) >= 20
        && {allPlayers findIf { alive _x && {(side group _x) isEqualTo _enemySide} && {_x distance _dog <= 300} } != -1}) then {
        [_dog, ["bark_hound", "bark1", "bark2"]] call RW_fnc_trSound;
        // Jittered so several dogs don't bark in unison.
        _dog setVariable ["RW_tracker_lastAmbient", time - 5 + random 10];
    };

    if (_handlers isNotEqualTo []) then {
        private _handler = _handlers select 0;
        private _lead = _settings get "dogLead";
        _dog doFollow _handler;
        _dog doWatch (_handler modelToWorld [0, _lead + 10, 0]);

        // The dog's move speed comes from its animation, chosen by how far it is from its spot ahead of the handler.
        private _gap = _dog distance (_handler modelToWorld [0, _lead, 0]);
        private _handlerSpeed = speed _handler;
        switch (true) do {
            case (_gap < 5 && {_handlerSpeed < 5}): { "Dog_Stop" call _fnc_anim };
            case (_gap < 10 && {_handlerSpeed < 8}): { "Dog_Walk" call _fnc_anim };
            case (_gap < 20): { "Dog_Run" call _fnc_anim };
            default { "Dog_Sprint" call _fnc_anim };
        };
    };
};

_dog setVectorUp surfaceNormal getPosATL _dog;
