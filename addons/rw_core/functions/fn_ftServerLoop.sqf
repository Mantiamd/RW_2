/*
    Server, every 3 s for the rest of the session: lays footprints for Foot Patrols and Area Patrols. Started by
    RW_fnc_initFootprints.

    Who leaves prints:
    - a group on the map with "RW_ftKey" set (RW_fnc_fpSpawn, RW_fnc_apSpawn): at its leader, while he is on foot;
    - a cached Foot Patrol walking as data (RW_ft_patrols, RW_fnc_fpCreate): at the position RW_fnc_fpCache gives
      it, so a patrol nobody has seen still leaves a trail.

    Each patrol's prints live in 8 m cells (key "<patrol key>|<cell x>|<cell y>"). A patrol walking into a cell
    lays a print there pointing the way it came from its previous print, and a patrol that walks back through a
    cell replaces the print it left there before, so a trail shows the latest pass only and a patrol never holds
    more prints than the cells it covers. Two patrols on one trail keep their own prints.

    No print on water, on a bridge or on a paved road (road types ROAD and MAIN ROAD); trails and tracks take them.
    The group size sets how many tiles lie side by side: 1 for up to 3 men, 2 for 4 to 7, 3 for 8 or more.
    Prints are removed 45 minutes after they were made, and the oldest go first over 4000 in all.
*/
if (!isServer) exitWith {};

private _cell = 8;
private _life = 2700;
private _max = 4000;
private _lastExpire = time;
private _targets = [0, -2] select isDedicated;

// Returns the new "last" state for a walker: [cell key, position], or the old one when nothing changed.
// Adds a print to _adds when the walker entered a new cell.
private _fnc_step = {
    params ["_key", "_pos", "_men", "_tex", "_last"];
    _pos = [_pos select 0, _pos select 1];
    private _cellKey = format ["%1|%2|%3", _key, floor ((_pos select 0) / _cell), floor ((_pos select 1) / _cell)];
    if (_last isEqualTo []) exitWith { [_cellKey, _pos] };
    _last params ["_lastCell", "_lastPos"];
    if (_cellKey isEqualTo _lastCell) exitWith { _last };
    private _dir = _lastPos getDir _pos;
    private _ok = !surfaceIsWater _pos;
    if (_ok) then {
        // getRoadInfo: map type first, bridge flag ninth (as RW_fnc_rnInfo reads it).
        _ok = (_pos nearRoads 4) findIf {
            (getRoadInfo _x) params ["_type", "", "", "", "", "", "", "", "_bridge"];
            _type in ["ROAD", "MAIN ROAD"] || {_bridge}
        } == -1;
    };
    if (_ok) then {
        private _tiles = [1, 2, 3] select ((parseNumber (_men >= 4)) + (parseNumber (_men >= 8)));
        private _print = [_pos select 0, _pos select 1, round _dir, _tiles, _tex];
        RW_ft_store set [_cellKey, _print];
        RW_ft_time set [_cellKey, time];
        _adds pushBack [_cellKey, _print];
    };
    [_cellKey, _pos]
};

while { true } do {
    sleep 3;
    private _adds = [];

    // Groups on the map.
    {
        private _group = _x;
        private _key = _group getVariable ["RW_ftKey", ""];
        if (_key isNotEqualTo "") then {
            private _leader = leader _group;
            if (alive _leader && {isNull objectParent _leader}) then {
                private _tex = _group getVariable ["RW_ftTex", -1];
                if (_tex < 0) then {
                    _tex = [_group getVariable ["RW_ftSettings", createHashMap], (units _group) apply { typeOf _x }] call RW_fnc_ftFootwear;
                    _group setVariable ["RW_ftTex", _tex];
                };
                private _men = { alive _x && {isNull objectParent _x} && {(_x distance2D _leader) < 30} } count units _group;
                _group setVariable ["RW_ftLast", [_key, getPosASL _leader, _men, _tex, _group getVariable ["RW_ftLast", []]] call _fnc_step];
            };
        };
    } forEach allGroups;

    // Cached Foot Patrols walking as data. RW_fnc_fpCache keeps the patrol's live entity list in "entities".
    {
        _x params ["_patrol", "_settings"];
        private _key = "fp:" + (_patrol get "id");
        {
            private _entity = _x;
            // On the map its group lays the prints; when it goes back to data it starts afresh from where it is.
            if (_entity getOrDefault ["live", false]) then { _entity set ["ftLast", []] };
            if (!(_entity getOrDefault ["live", false]) && {!(_entity getOrDefault ["done", false])} && {!isNil { _entity get "pos" }}) then {
                private _tex = _entity getOrDefault ["ftTex", -1];
                if (_tex < 0) then {
                    _tex = [_settings, (_entity getOrDefault ["men", []]) apply { _x select 0 }] call RW_fnc_ftFootwear;
                    _entity set ["ftTex", _tex];
                };
                // A patrol at an end pause stands still and lays nothing new.
                _entity set ["ftLast", [_key, _entity get "pos", count (_entity getOrDefault ["men", []]), _tex, _entity getOrDefault ["ftLast", []]] call _fnc_step];
            };
        } forEach (_patrol getOrDefault ["entities", []]);
    } forEach RW_ft_patrols;

    // Ageing and the cap.
    private _removes = [];
    if (time - _lastExpire >= 30) then {
        _lastExpire = time;
        private _now = time;
        _removes = (keys RW_ft_time) select { _now - (RW_ft_time get _x) > _life };
        private _excess = (count RW_ft_time) - (count _removes) - _max;
        if (_excess > 0) then {
            private _byAge = ((keys RW_ft_time) - _removes) apply { [RW_ft_time get _x, _x] };
            _byAge sort true;
            _removes append ((_byAge select [0, _excess]) apply { _x select 1 });
        };
        { RW_ft_store deleteAt _x; RW_ft_time deleteAt _x } forEach _removes;
    };

    if (_adds isNotEqualTo [] || {_removes isNotEqualTo []}) then {
        [_adds, _removes] remoteExecCall ["RW_fnc_ftApply", _targets];
    };
};
