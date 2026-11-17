/*
    Server-side handler for #rwdebug and the ACE menu: turns the requesting admin's debug markers on or off.
    Turning them on sends every marker drawn so far, so an admin who joins mid-mission sees the same as everyone else.
*/
if (!isServer) exitWith {};

private _owner = remoteExecutedOwner;

// Same rule as #rwperf: the player on the server's own machine is always admin; remote players must be logged in.
private _isHost = hasInterface && {_owner in [0, clientOwner]};
if (!_isHost && {admin _owner != 2}) exitWith {
    ["RW Core: Debug markers require being logged in as admin."] remoteExec ["systemChat", _owner];
};
if (isNil "RW_debug_markers") exitWith {
    ["RW Core: No RW system has debug on in this mission."] remoteExec ["systemChat", _owner];
};
// Stored as clientOwner because RW_fnc_dbDraw re-checks the host against it.
if (_isHost) then { _owner = clientOwner };

// Dropped first so an admin who logged out and back in toggles on rather than off.
RW_debug_viewers = RW_debug_viewers select { (hasInterface && {_x == clientOwner}) || {admin _x == 2} };

if (_owner in RW_debug_viewers) exitWith {
    RW_debug_viewers = RW_debug_viewers - [_owner];
    ["", []] remoteExec ["RW_fnc_dbShow", _owner];
    ["RW Core: Debug markers off."] remoteExec ["systemChat", _owner];
};

RW_debug_viewers pushBack _owner;
{ [_x, _y] remoteExec ["RW_fnc_dbShow", _owner] } forEach RW_debug_markers;
["RW Core: Debug markers on. Type #rwdebug again to turn them off."] remoteExec ["systemChat", _owner];
