/*
    Ignore Aircraft once-a-second tick: lists the hostile aircraft that are ignored right now, with their crews, and
    applies that list to every local group of the side. Server only; run by the CBA per-frame handler the module
    starts.

    An aircraft with RW_ia_ignore set to true or false keeps that answer whatever its height and speed.
    Parachutes are never ignored.
*/
private _settings = RW_ia_settings;
private _side = RW_ia_side;
private _debug = _settings get "debug";

private _ignored = [];
private _markers = [];

if (_settings get "enabled") then {
    {
        private _air = _x;
        private _crew = (crew _air) select { alive _x };
        if (_crew isEqualTo [] || {_air isKindOf "ParachuteBase"} || {(_side getFriend (side _air)) >= 0.6}) then { continue };

        private _was = _air getVariable ["RW_ia_ignored", false];
        private _ignore = _air getVariable "RW_ia_ignore";
        if (isNil "_ignore" || {!(_ignore isEqualType true)}) then {
            private _type = typeOf _air;
            private _always = RW_ia_airTypes get _type;
            if (isNil "_always") then {
                _always = ((_settings get "aircraftClassnames") findIf { _type isKindOf _x }) != -1;
                RW_ia_airTypes set [_type, _always];
            };
            // getPos is the height above the surface below, which is the sea when the aircraft is over water.
            _ignore = _always || {[(getPos _air) select 2, speed _air, _was, _settings] call RW_fnc_iaIgnorable};
        };

        if (_ignore isNotEqualTo _was) then {
            _air setVariable ["RW_ia_ignored", _ignore];
            if (_debug) then {
                diag_log format ["RW Ignore Aircraft: %1 is %2 at %3 m and %4 km/h.", typeOf _air,
                    ["a target again", "ignored"] select _ignore, round ((getPos _air) select 2), round speed _air];
            };
        };

        if (_ignore) then {
            _ignored pushBack _air;
            _ignored append _crew;
        };

        if (_debug) then {
            _markers pushBack ["icon", getPosATL _air, "mil_triangle", ["ColorRed", "ColorGrey"] select _ignore,
                format ["%1 %2m", ["TARGET", "IGNORED"] select _ignore, round ((getPos _air) select 2)], getDir _air, 0.8];
        };
    } forEach (entities [["Air"], [], false, true]);
};

{
    if (local _x && {side _x == _side}) then { [_x, _ignored] call RW_fnc_iaGroup };
} forEach allGroups;

// Checked every tick because debug can be switched live from the debug console.
["ignoreAircraft", _markers] call RW_fnc_dbDraw;
