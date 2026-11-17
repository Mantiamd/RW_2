/*
    Smarter AA once-a-second tick: rescans for guns now and then, lists the aircraft that can be heard, runs every
    managed gun's state, and records a detection whenever an aircraft is newly heard. Server only; run by the CBA
    per-frame handler the module starts.
*/
private _s = RW_aa_settings;

if !(_s get "enabled") exitWith {
    {
        if ((_x getVariable ["RW_aa_state", "IDLE"]) != "IDLE") then {
            private _gunner = gunner _x;
            if (!isNull _gunner && {alive _gunner} && {!isPlayer _gunner}) then { _gunner doWatch objNull };
            _x setVariable ["RW_aa_state", "IDLE"];
            _x setVariable ["RW_aa_target", objNull];
        };
    } forEach RW_aa_guns;
};

RW_aa_scanCounter = RW_aa_scanCounter + 1;
if (RW_aa_scanCounter >= (_s get "scanEvery")) then {
    RW_aa_scanCounter = 0;
    call RW_fnc_aaScanGuns;
};

private _airList = [];
{
    if (alive _x && {isEngineOn _x}) then {
        private _range = switch ([_x] call RW_fnc_aaAirType) do {
            case "helo": { _s get "audibleRangeHelo" };
            case "plane": { _s get "audibleRangePlane" };
            default { 0 };
        };
        if (_range > 0) then { _airList pushBack [_x, _range] };
    };
} forEach (entities [["Helicopter", "Plane"], [], false, true]);

private _heardNow = [];
{
    private _heard = [_x, _airList] call RW_fnc_aaGunTick;
    if (!isNull _heard) then { _heardNow pushBackUnique _heard };
} forEach RW_aa_guns;

private _changed = false;
{
    // Kept while the aircraft is heard, so a kill can still name the players after they died in the crash.
    private _player = ((crew _x) select { isPlayer _x }) param [0, objNull];
    if (!isNull _player) then { _x setVariable ["RW_aa_by", groupId group _player] };

    if !(_x in RW_aa_heard) then {
        RW_aa_result set ["detected", true];
        [RW_aa_result, "detected", getPosATL _x] call RW_fnc_recordContact;
        _changed = true;
        if (_s get "debug") then {
            diag_log format ["RW Smarter AA: detected %1 at grid %2.", typeOf _x, [getPosATL _x] call RW_fnc_posToGrid];
        };
    };
} forEach _heardNow;
RW_aa_heard = _heardNow;

if (_changed) then { [] call RW_fnc_aaReport };

// Checked every tick because debug can be switched live from the debug console.
if (_s get "debug") then {
    call RW_fnc_aaDebugDraw;
} else {
    ["smarterAA", []] call RW_fnc_dbDraw;
};
