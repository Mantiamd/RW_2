/*
    Writes the open notebook into this player's profile. Client only.
*/
if (!hasInterface) exitWith { false };
if (isNil "RW_notebook_KEY" || {RW_notebook_KEY isEqualTo ""}) exitWith { false };

private _headers = RW_notebook_HEADERS;
if !(_headers isEqualType []) then { _headers = [] };
while {count _headers < 12} do { _headers pushBack "" };
if (count _headers > 12) then { _headers resize 12 };

private _pages = RW_notebook_PAGES;
if !(_pages isEqualType []) then { _pages = [] };
while {count _pages < 12} do { _pages pushBack "" };
if (count _pages > 12) then { _pages resize 12 };

private _spread = RW_notebook_SPREAD;
if !(_spread isEqualType 0) then { _spread = 0 };

profileNamespace setVariable [RW_notebook_KEY, [_headers, _pages, _spread max 0]];
saveProfileNamespace;

RW_notebook_HEADERS = _headers;
RW_notebook_PAGES = _pages;
RW_notebook_SPREAD = _spread max 0;

true
