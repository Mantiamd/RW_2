/*
    Client, every 1.5 s (RW_fnc_initFootprints): draws the footprints within 30 m of the player and deletes the
    ones he has left more than 40 m behind.

    A print is 1 to 3 flat 1 m texture panels (UserTexture1m_F, created on this machine only) side by side, laid on
    the ground and tilted to the slope, the top of the texture pointing the way the patrol walked. Each texture is
    one man's steps over a metre, so a bigger group shows as more lines of steps. A little random spread, fixed per
    print, keeps the tiles from looking stamped.
*/
if (isNull player || {isNil "RW_ft_c"}) exitWith {};

private _show = 30;
private _me = getPosASL (vehicle player);

// Over a copy of the keys: this runs scheduled and RW_fnc_ftApply may change RW_ft_c between two prints.
{
    private _key = _x;
    private _print = RW_ft_c getOrDefault [_key, []];
    if (_print isEqualTo []) then { continue };
    _print params ["_px", "_py", "_dir", "_tiles", "_tex"];
    private _d = _me distance2D [_px, _py];
    private _objs = RW_ft_obj getOrDefault [_key, []];
    if (_d < _show) then {
        // Unscheduled, so RW_fnc_ftApply cannot replace or remove the print between building its panels and storing them.
        if (_objs isEqualTo []) then { isNil {
            if !((RW_ft_c getOrDefault [_key, []]) isEqualTo _print) exitWith {};
            private _texture = RW_ft_textures param [_tex, RW_ft_textures select 0];
            // Seed from the position, so every machine lays the same print the same way.
            private _seed = floor ((_px * 13 + _py * 7) mod 1000);
            // [offset right, offset forward] of each tile.
            private _layout = [[[0, 0]], [[-0.3, 0.1], [0.3, -0.1]], [[-0.5, 0], [0, 0.25], [0.5, -0.1]]] select ((_tiles - 1) max 0 min 2);
            {
                _x params ["_right", "_forward"];
                private _heading = _dir + ((_seed + _forEachIndex * 31) random 12) - 6;
                private _pos = [
                    _px + (sin _dir) * _forward + (cos _dir) * _right,
                    _py + (cos _dir) * _forward - (sin _dir) * _right,
                    0
                ];
                _pos set [2, getTerrainHeightASL _pos];
                private _normal = surfaceNormal _pos;
                _pos set [2, (_pos select 2) + 0.015 + 0.002 * _forEachIndex];
                private _panel = "UserTexture1m_F" createVehicleLocal [0, 0, 0];
                _panel enableSimulation false;
                _panel setObjectTexture [0, _texture];
                _panel setPosASL _pos;
                // Flat and face up: the panel's front faces along its direction vector, so that points into the
                // ground, and its up vector is the heading along the slope (as Spoorsnyer lays its decals).
                private _ahead = [sin _heading, cos _heading, 0];
                _ahead = vectorNormalized (_ahead vectorDiff (_normal vectorMultiply (_ahead vectorDotProduct _normal)));
                _panel setVectorDirAndUp [_normal vectorMultiply -1, _ahead];
                _objs pushBack _panel;
            } forEach _layout;
            RW_ft_obj set [_key, _objs];
        } };
    } else {
        if (_objs isNotEqualTo [] && {_d > _show + 10}) then {
            { deleteVehicle _x } forEach _objs;
            RW_ft_obj deleteAt _key;
        };
    };
} forEach (keys RW_ft_c);
