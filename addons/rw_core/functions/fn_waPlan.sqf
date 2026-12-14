/*
    Decides the herd and the flock for each grid square on a route. Returns site data and creates nothing.

    _claimed remembers squares already used, as "<spacing>:<x>:<y>:buffalo" and the same with ":seagull".
    A square gets one species. With both switched on they alternate along the route, so the markers do not
    sit on top of each other. A herd or a flock takes its square only when the bank is within reach.
    A flock roll that places nothing still takes the square, so a second lane does not roll it again.
*/
params [
    ["_route", [], [[]]],
    ["_settings", createHashMap, [createHashMap]],
    ["_isWater", { true }, [{}]],
    ["_claimed", createHashMap, [createHashMap]]
];

if (!(_settings getOrDefault ["waterBuffalo", false]) && {!(_settings getOrDefault ["seagulls", false])}) exitWith { [] };

private _spacing = _settings getOrDefault ["animalSpacing", 1000];
private _points = [_route, _spacing, _isWater] call RW_fnc_waSites;
// No herd or flock inside a Home Base's exclusion area. The margin covers the bank search and the herd's spread.
_points = _points select { [_x, (_settings getOrDefault ["buffaloSearch", 50]) + 20] call RW_fnc_hbOutside };
private _sites = [];
private _herdOn = _settings getOrDefault ["waterBuffalo", false];
private _flockOn = _settings getOrDefault ["seagulls", false];
private _turn = 0;

{
    private _water = _x;
    private _key = format ["%1:%2:%3", _spacing, floor ((_water select 0) / _spacing), floor ((_water select 1) / _spacing)];
    // Both species follow the river, on alternate squares. One species uses every square.
    private _herdTurn = _herdOn && {!_flockOn || {(_turn % 2) == 0}};
    private _flockTurn = _flockOn && {!_herdOn || {(_turn % 2) == 1}};
    _turn = _turn + 1;

    private _buffalo = [];
    private _facing = 0;
    if (_herdTurn && {!((_key + ":buffalo") in _claimed)}) then {
        private _shore = [
            _water,
            _settings getOrDefault ["buffaloSearch", 50],
            _settings getOrDefault ["buffaloShoreMin", 1],
            _settings getOrDefault ["buffaloShoreMax", 2],
            _isWater
        ] call RW_fnc_waShore;
        if (_shore isNotEqualTo []) then {
            _shore params ["_spot", "_dir"];
            _facing = _dir;
            _claimed set [_key + ":buffalo", true];
            private _min = _settings getOrDefault ["buffaloMin", 1];
            private _max = _settings getOrDefault ["buffaloMax", _min];
            private _count = _min + floor random (((_max - _min) max 0) + 1);
            // Along the bank, centred on the spot, so a pair does not stand inside each other.
            private _bank = (_dir + 90) mod 360;
            for "_i" from 0 to (_count - 1) do {
                private _shift = (_i - ((_count - 1) / 2)) * 5;
                private _along = [
                    (_spot select 0) + (sin _bank) * _shift,
                    (_spot select 1) + (cos _bank) * _shift,
                    0
                ];
                if (_along call _isWater) then {
                    _along = [
                        (_spot select 0) - (sin _bank) * _shift,
                        (_spot select 1) - (cos _bank) * _shift,
                        0
                    ];
                };
                if (_along call _isWater) then { _along = _spot };
                _buffalo pushBack _along;
            };
        };
    };

    // Seagulls start on the ground 2 m inland. Their own simulation lifts them off the bank.
    private _birds = [];
    if (_flockTurn && {!((_key + ":seagull") in _claimed)}) then {
        private _shore = [
            _water,
            _settings getOrDefault ["buffaloSearch", 50],
            2,
            2,
            _isWater
        ] call RW_fnc_waShore;
        if (_shore isNotEqualTo []) then {
            _claimed set [_key + ":seagull", true];
            if (random 100 < (_settings getOrDefault ["seagullChance", 50])) then {
                _shore params ["_spot", "_dir"];
                if (_buffalo isEqualTo []) then { _facing = _dir };
                private _count = _settings getOrDefault ["seagullCount", 6];
                private _bank = (_dir + 90) mod 360;
                for "_i" from 0 to (_count - 1) do {
                    private _shift = (_i - ((_count - 1) / 2)) * 4;
                    private _along = [
                        (_spot select 0) + (sin _bank) * _shift,
                        (_spot select 1) + (cos _bank) * _shift,
                        0
                    ];
                    if (_along call _isWater) then {
                        _along = [
                            (_spot select 0) - (sin _bank) * _shift,
                            (_spot select 1) - (cos _bank) * _shift,
                            0
                        ];
                    };
                    if (_along call _isWater) then { _along = _spot };
                    _birds pushBack _along;
                };
            };
        };
    };

    if (_buffalo isNotEqualTo [] || {_birds isNotEqualTo []}) then {
        _sites pushBack (createHashMapFromArray [
            ["water", _water],
            ["buffalo", _buffalo],
            ["facing", _facing],
            ["seagulls", _birds isNotEqualTo []],
            ["seagull", _birds]
        ]);
    };
} forEach _points;

_sites
