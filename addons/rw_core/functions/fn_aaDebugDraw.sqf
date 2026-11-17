/*
    Debug overlay: one map arrow per managed gun pointing where its barrel actually points, coloured by state.
    The text flags why a gun is or isn't firing: L the crew can see the target, E the target is inside the game AI's
    real range, V the turret can elevate to it. Drawn through RW_fnc_dbDraw under the fixed ID smarterAA.
*/
private _s = RW_aa_settings;

private _markers = RW_aa_guns apply {
    private _gun = _x;
    private _state = _gun getVariable ["RW_aa_state", "IDLE"];
    private _target = _gun getVariable ["RW_aa_target", objNull];
    private _info = [_gun] call RW_fnc_aaGunInfo;

    private _bearing = getDir _gun;
    if ((_info get "weapon") != "") then {
        private _dir = _gun weaponDirection (_info get "weapon");
        _bearing = ((_dir select 0) atan2 (_dir select 1) + 360) mod 360;
    };

    private _color = switch (_state) do {
        case "PREPPED": { "ColorYellow" };
        case "BLINDFIRE": { "ColorOrange" };
        case "AIMEDFIRE": { "ColorPink" };
        case "ENGAGING": { "ColorRed" };
        case "OFF": { "ColorBlack" };
        default { "ColorWhite" };
    };

    private _text = _state;
    if (!isNull _target) then {
        private _distance = _gun distance _target;
        private _seen = _gun getVariable "RW_aa_seen";
        private _l = if (isNil "_seen") then { "?" } else { ["-", "+"] select _seen };
        private _e = ["-", "+"] select (_distance <= (_info get "engineRange") * (_s get "willingFactor"));
        private _rise = ((getPosASL _target) select 2) - ((getPosASL _gun) select 2);
        private _elevation = asin ((_rise / (_distance max 1)) max -1 min 1);
        private _v = ["-", "+"] select (_elevation <= (_info get "maxElev") - 2 && {_elevation >= (_info get "minElev") + 2});
        _text = format ["%1 %2m L%3 E%4 V%5", _state, round _distance, _l, _e, _v];
    };

    ["icon", getPosATL _gun, "mil_arrow", _color, _text, _bearing, 0.8]
};

["smarterAA", _markers] call RW_fnc_dbDraw;
