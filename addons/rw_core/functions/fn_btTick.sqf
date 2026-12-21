/*
    The shared Booby Trap Area watcher, every second. The first living player of the trigger side inside the trigger
    radius places the traps once. A player in a vehicle counts: driving into the area should arm it. After that the
    area is dropped from the watcher. Detonated and disarmed traps stay gone. Server only.
*/
if (!isServer || {isNil "RW_bt_areas"}) exitWith {};

private _sideKeys = ["east", "west", "independent", "civilian"];
private _sides = [east, west, independent, civilian];

{
    private _area = _x;
    private _settings = _area get "settings";
    private _side = _sides select (_sideKeys find (_settings get "triggerSide"));
    private _pos = _area get "pos";
    private _radius = _settings get "triggerRadius";
    private _index = allPlayers findIf {
        alive _x && {(side group _x) isEqualTo _side} && {_x distance2D _pos < _radius}
    };
    if (_index != -1) then {
        private _min = _settings get "countMin";
        private _max = _settings get "countMax";
        private _count = _min + floor random ((_max - _min) + 1);
        private _id = _area get "id";
        private _positions = [
            _pos, 0, _settings get "radius", _settings get "trapClasses", _count, _area,
            format ["Booby Trap Area '%1'", _id], "detonated", "disarmed", _settings get "triggerSide"
        ] call RW_fnc_btPlace;

        _area set ["positions", _positions];
        _area set ["placed", count _positions];
        _area set ["status", "placed"];
        [_area] call RW_fnc_btReport;

        if (_settings get "debug") then {
            diag_log format ["RW Booby Trap Area '%1': %2 came within %3 m, so %4 traps were placed.",
                _id, name (allPlayers select _index), _radius, count _positions];
        };
    };
} forEach RW_bt_areas;

RW_bt_areas = RW_bt_areas select { (_x get "status") == "armed" };
if (RW_bt_areas isEqualTo [] && {!isNil "RW_bt_handler"}) then {
    [RW_bt_handler] call CBA_fnc_removePerFrameHandler;
    RW_bt_handler = nil;
};
