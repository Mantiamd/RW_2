/*
    Builds composition entries (see RW_fnc_parseComposition) from grabbed objects, given as [classname, posATL,
    direction]. The centre is the middle of the objects' bounding box, so a composition grabs the same however the
    grabber approached it. Offsets keep the map axes, because compositions are built facing north. The object of a
    target class nearest the centre gets true as its fourth value.
    _targetClasses are lower-case classnames. Returns [entries, target index or -1].
*/
params [["_objects", [], [[]]], ["_targetClasses", [], [[]]]];

if (_objects isEqualTo []) exitWith { [[], -1] };

private _xs = _objects apply { (_x select 1) select 0 };
private _ys = _objects apply { (_x select 1) select 1 };
private _centre = [((selectMin _xs) + (selectMax _xs)) / 2, ((selectMin _ys) + (selectMax _ys)) / 2];

// Centimetres are finer than anyone places objects, and the shorter numbers keep import files small.
private _fnc_round = { (round (_this * 100)) / 100 };

private _entries = _objects apply {
    _x params ["_class", "_pos", "_dir"];
    [
        _class,
        [((_pos select 0) - (_centre select 0)) call _fnc_round, ((_pos select 1) - (_centre select 1)) call _fnc_round, (_pos select 2) call _fnc_round],
        _dir call _fnc_round
    ]
};

private _targetIndex = -1;
private _bestDistance = 1e10;
{
    if ((toLower (_x select 0)) in _targetClasses) then {
        private _offset = _x select 1;
        private _distance = (_offset select 0) ^ 2 + (_offset select 1) ^ 2;
        if (_distance < _bestDistance) then {
            _bestDistance = _distance;
            _targetIndex = _forEachIndex;
        };
    };
} forEach _entries;

if (_targetIndex != -1) then { (_entries select _targetIndex) pushBack true };

[_entries, _targetIndex]
