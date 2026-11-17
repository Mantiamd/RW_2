/*
    Courage and commanding multiplier for a planted-card count. 1 until the count reaches the threshold.
    The first drop happens on the threshold card, then once more per card, and it stops at the floor.

    _reduction and _floor are percents of the configured skill. 10 and 25 with a threshold of 3
    leave 90 percent at 3 cards and bottom out at 25 percent on the 10th.
*/
params [["_planted", 0, [0]], ["_threshold", 1, [0]], ["_reduction", 10, [0]], ["_floor", 25, [0]]];

if (_planted < _threshold || {_reduction <= 0}) exitWith { 1 };

private _remain = 100 - ((_planted - _threshold + 1) * _reduction);
(_remain max _floor) / 100
