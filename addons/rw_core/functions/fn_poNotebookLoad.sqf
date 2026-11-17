/*
    Loads this player's notebook from their profile. An older Recondo Wars save is read once when RW has none yet.
    Client only.
*/
if (!hasInterface) exitWith { false };

private _uid = getPlayerUID player;
if (_uid isEqualTo "") exitWith {
    RW_notebook_HEADERS = [];
    RW_notebook_PAGES = [];
    for "_i" from 0 to 11 do {
        RW_notebook_HEADERS pushBack "";
        RW_notebook_PAGES pushBack "";
    };
    RW_notebook_SPREAD = 0;
    false
};

private _key = format ["RW_NOTEBOOK_%1", _uid];
RW_notebook_KEY = _key;

private _saved = profileNamespace getVariable [_key, []];
if (_saved isEqualTo []) then {
    _saved = profileNamespace getVariable [format ["RECONDO_NOTEBOOK_%1", _uid], []];
};

private _headers = [];
private _pages = [];
private _spread = 0;

if (_saved isEqualType [] && {count _saved >= 3}) then {
    _headers = _saved param [0, [], [[]]];
    _pages = _saved param [1, [], [[]]];
    _spread = _saved param [2, 0, [0]];
} else {
    if (_saved isEqualType [] && {count _saved >= 2}) then {
        _pages = _saved param [0, [], [[]]];
        _spread = _saved param [1, 0, [0]];
    };
};

if !(_headers isEqualType []) then { _headers = [] };
if !(_pages isEqualType []) then { _pages = [] };

while {count _headers < 12} do { _headers pushBack "" };
if (count _headers > 12) then { _headers resize 12 };
while {count _pages < 12} do { _pages pushBack "" };
if (count _pages > 12) then { _pages resize 12 };

RW_notebook_HEADERS = _headers;
RW_notebook_PAGES = _pages;
RW_notebook_SPREAD = _spread max 0;

true
