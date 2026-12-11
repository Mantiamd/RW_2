/*
    Puts one imported body or bag back where it was, under its imported id, and tracks it. Returns true when it is
    in the world.

    A bag is created as its class (an ACE_bodyBagObject or one of its coloured subclasses), so ACE drags it and
    loads it as cargo as it does any body bag, and Player Options' Carry body bags covers carrying. A body is laid
    dead by RW_fnc_rmBody.

    A row whose class isn't loaded, or that the game would not create, is warned about and still tracked with no
    object: the export lists it unchanged, so the backend doesn't lose it to a missing mod. Server only.
*/
params [["_row", createHashMap, [createHashMap]]];

if (!isServer) exitWith { false };

private _entry = +_row;
private _obj = objNull;

if ((_entry get "kind") isEqualTo "bag") then {
    private _class = _entry get "class";
    if (isClass (configFile >> "CfgVehicles" >> _class) && {_class isKindOf "ACE_bodyBagObject"}) then {
        isNil {
            _obj = createVehicle [_class, [0, 0, 0], [], 0, "CAN_COLLIDE"];
            if (!isNull _obj) then {
                private _pos = _entry get "pos";
                _obj setDir (_entry get "dir");
                _obj setPosATL _pos;
                _obj setVectorUp (surfaceNormal _pos);
                _obj setVariable ["RW_rm_id", _entry get "id", true];
            };
        };
    };
} else {
    _obj = [_entry] call RW_fnc_rmBody;
};

if (isNull _obj) then {
    [format ["Remains could not put back %1 '%2' (%3), so it is reported unchanged.",
        _entry get "kind", _entry get "id", [_entry get "class", _entry get "unitClass"] select ((_entry get "kind") isEqualTo "body")]] call RW_fnc_warn;
    _entry set ["missing", true];
};

_entry set ["obj", _obj];
[_entry] call RW_fnc_rmTrack;

if (RW_rm_debug && {!isNull _obj}) then {
    diag_log format ["RW Remains: put back %1, a %2 %3 at %4, died %5 %6.", _entry get "id", typeOf _obj, _entry get "kind",
        (_entry get "pos") apply { round _x }, _entry get "diedDate", _entry get "diedTime"];
};

!isNull _obj
