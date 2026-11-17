/*
    Debug map markers: replaces everything _owner has drawn with _markers and sends the change to the admins viewing
    debug markers (#rwdebug, RW_fnc_dbRequest). _owner is any unique text, usually the system ID. An empty _markers
    list removes the owner's markers. Server only; systems call it only while their debug setting is on.

    Each marker is one of:
        ["icon", pos, markerType, color, text]    an optional 6th value is the direction, a 7th the size (default 1)
        ["circle", pos, radius, color]
        ["line", [pos, pos, ...], color]

    The markers are created locally on each viewer's machine, because a global marker can't be hidden from players
    and debug markers would give objective locations away.
*/
params [["_owner", "", [""]], ["_markers", [], [[]]]];

if (!isServer) exitWith {};

// Systems clear their markers whenever debug is off; that must not make the mission look like it has debug on.
if (isNil "RW_debug_markers" && {_markers isEqualTo []}) exitWith {};

if (isNil "RW_debug_markers") then {
    RW_debug_markers = createHashMap;
    // Single player has no admin login, and nobody else to hide the markers from.
    RW_debug_viewers = [[], [clientOwner]] select (!isMultiplayer && hasInterface);
    // Lets clients show the ACE menu entry only in missions that draw debug markers.
    RW_debug_active = true;
    publicVariable "RW_debug_active";
};

if (_markers isEqualTo (RW_debug_markers getOrDefault [_owner, []])) exitWith {};

if (_markers isEqualTo []) then {
    RW_debug_markers deleteAt _owner;
} else {
    RW_debug_markers set [_owner, _markers];
};

// A remote admin who logs out or disconnects no longer passes, so the list cleans itself.
RW_debug_viewers = RW_debug_viewers select { (hasInterface && {_x == clientOwner}) || {admin _x == 2} };
if (RW_debug_viewers isNotEqualTo []) then {
    [_owner, _markers] remoteExec ["RW_fnc_dbShow", RW_debug_viewers];
};
