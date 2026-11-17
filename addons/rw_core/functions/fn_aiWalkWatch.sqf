/*
    Per-frame handler (5 s). Releases force-walk groups whose leader knows about a real enemy,
    and clears force walk on local units whose group was released on another machine.

    Spotting fires no unit event handler, so this is what lets a group run when it sees someone
    before any shots. A patrol left in STEALTH or COMBAT by its own module keeps walking until
    that contact. Signal targets are skipped: they exist only so a tracker can fire into the air.
*/
{
    private _group = _x;
    if ((units _group) findIf { _x getVariable ["RW_aiTweaks_forceWalk", false] } < 0) then { continue };
    if (_group getVariable ["RW_tracker_signalShot", false]) then { continue };

    private _released = _group getVariable ["RW_aiTweaks_walkReleased", false];
    if (!_released) then {
        private _leader = leader _group;
        if (alive _leader && {local _leader}) then {
            private _enemy = _leader findNearestEnemy _leader;
            if (!isNull _enemy && {!(_enemy getVariable ["RW_signalTarget", false])}) then {
                [_group] call RW_fnc_aiReleaseWalk;
                _released = true;
            };
        };
    };

    if (_released) then {
        {
            if (local _x && {_x getVariable ["RW_aiTweaks_forceWalk", false]}) then {
                _x forceWalk false;
            };
        } forEach units _group;
    };
} forEach allGroups;
