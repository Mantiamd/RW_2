/*
    Decides whether one ground surface is farmland.
    An explicit surface list is the whole answer, because a map's own names beat a guess.
    With no list, a surface matches when its name or any of its clutter files contains a farm word.
*/
params [["_surface", "", [""]], ["_files", [], [[]]], ["_keywords", [], [[]]], ["_explicit", [], [[]]]];

if (_explicit isNotEqualTo []) exitWith { _surface in _explicit };
if (_keywords isEqualTo []) exitWith { false };

private _haystack = _surface;
{ _haystack = _haystack + " " + _x } forEach _files;
_keywords findIf { _x isNotEqualTo "" && {_haystack find _x >= 0} } != -1
