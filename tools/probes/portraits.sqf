/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated]: a file-photo portrait of every plain character face, for the
    Recondo Wars Backend Manager (request: RWBM docs\RW2_PORTRAITS_REQUEST.md, re-shoot of 3 Dec 2026).
    Faces: every rtbf_cc_* class in CfgFaces that does not end in _camo (65 at the time of writing).
    The server sets midday with light cloud (soft light, no hard shadows) and no fog or rain, then sends the studio to
    the test player's machine, which builds it locally and takes the shots:
    - one unarmed man (an agent, AI off), bareheaded, no facewear, NVGs, vest, webbing or pack, standing in the unarmed
      idle pose, facing south. At noon the sun is in the south, so it is behind the camera and his shadow falls on the
      ground, not the wall.
    - period clothes by set, each the uniformClass of a SOG unit class read from config (no uniform classname guessed):
      - US Advisors and Ortega (rtbf_cc_us_*): plain OD OG-107 fatigues from a vn_b_men_army_* or vn_b_men_sog_* class.
      - every Vietnamese set (LDNN, PRU, young, middle, older): a plain dark peasant shirt from a vn_c_men_* class.
      - then a second shot of every Vietnamese face in a plain khaki or green NVA uniform from a vn_o_men_nva_* class,
        rw_portrait_<face>_uniform.png (65 plain + 55 uniform = 120 at the time of writing).
      The class is picked from the loaded config by the uniform's and unit's names and textures (wanted words, words that
      rule a class out); set _usOverride, _vnOverride or _nvaOverride below to force a unit class. One class per outfit, so every face
      in a set wears the same. Every candidate is logged ("outfit candidate ...") so another can be chosen.
    - a plain light wall 3 m behind him, stacked until its top is 4 m above the camera, so nothing shows above it;
      terrain objects within 40 m hidden and grass off, on this machine only.
    - the same camera for every face: 1.5 m in front, level with a point 5 cm above the head bone, FOV 0.24 (headroom
      above the hair), no depth of field, HUD hidden.
    - for each face: setFace, a neutral expression, a wait for the textures, then rw_portrait_<face>.png and a second
      shot rw_portrait_<face>_alt.png 1.5 s later in case the first caught a blink.
    Logs "RWT PROBE set <set>: unit <class> uniform <class> '<name>'" per set, "RWT PROBE portrait <face> <file>" per
    face (or "... failed <reason>"), the wall and image size used, and finally "portraits: <n> of <total> taken" (uniform shots counted).
    About 11 minutes plus start-up.
*/
// Force a unit class for an outfit ("" = pick from config).
private _usOverride = "";
private _vnOverride = "";
private _nvaOverride = "";

private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3", isMultiplayer, isDedicated, name player] call _log;
player setCaptive true;
player allowDamage false;

private _faces = [];
{
    private _c = configName _x;
    if ((toLower _c) find "rtbf_cc_" == 0 && {(toLower _c) select [count _c - 5] isNotEqualTo "_camo"}) then { _faces pushBack _c };
} forEach ("true" configClasses (configFile >> "CfgFaces" >> "Man_A3"));
format ["plain rtbf_cc_* faces: %1 (65 expected)", count _faces] call _log;
if (_faces isEqualTo []) exitWith { "no plain rtbf_cc_* faces in CfgFaces: stopping" call _log; "portraits: 0 of 0 taken" call _log };

// Light: noon, light cloud for soft light, no rain or fog. Set on the server, so every machine has it.
private _date = date;
_date set [3, 12];
_date set [4, 0];
setDate _date;
0 setOvercast 0.45;
0 setRain 0;
0 setFog 0;
0 setLightnings 0;
forceWeatherChange;
sleep 3;
format ["date %1, overcast %2, fog %3, rain %4", date, overcast, fog, rain] call _log;

// Runs on the test player's machine.
private _studio = {
    params ["_faces", "_me", "_usOverride", "_vnOverride", "_nvaOverride"];
    private _send = { [_this, { diag_log text ("RWT PROBE " + _this) }] remoteExec ["call", 2] };

    // Picks the outfit for one kind ("us" or "vn"): the unit classes starting with one of _prefixes (scope 2), each
    // with a uniformClass that exists in CfgWeapons. A class is ruled out when its text (uniform and unit display
    // names, unit and uniform textures) holds a word of _avoid; of the rest the one whose text holds the earliest word
    // of _want wins, else the first. _override, when set and valid, wins outright. Returns [unit, uniform, name] or [].
    private _pick = {
        params ["_kind", "_prefixes", "_want", "_avoid", "_override"];
        private _cond = format ["getNumber (_x >> 'scope') == 2 && {%1}",
            (_prefixes apply { format ["(toLower configName _x) find '%1' == 0", _x] }) joinString " || "];
        private _cands = (_cond configClasses (configFile >> "CfgVehicles")) apply { configName _x };
        _cands sort true;
        private _best = [];
        private _bestRank = 1000;
        {
            private _c = _x;
            private _u = getText (configFile >> "CfgVehicles" >> _c >> "uniformClass");
            if (_u isNotEqualTo "" && {isClass (configFile >> "CfgWeapons" >> _u)}) then {
                private _uName = getText (configFile >> "CfgWeapons" >> _u >> "displayName");
                private _text = toLower ([_uName, getText (configFile >> "CfgVehicles" >> _c >> "displayName"),
                    ((getArray (configFile >> "CfgVehicles" >> _c >> "hiddenSelectionsTextures")) select { _x isEqualType "" }) joinString " ",
                    ((getArray (configFile >> "CfgWeapons" >> _u >> "hiddenSelectionsTextures")) select { _x isEqualType "" }) joinString " "] joinString " | ");
                private _bad = _avoid select { _text find _x >= 0 };
                private _rank = _want findIf { _text find _x >= 0 };
                if (_rank < 0) then { _rank = 999 };
                if (_forEachIndex < 80) then {
                    private _note = "no wanted word";
                    if (_rank < 999) then { _note = format ["wanted word '%1'", _want select _rank] };
                    if (_bad isNotEqualTo []) then { _note = "ruled out by " + (_bad joinString ",") };
                    format ["outfit candidate %1 %2 uniform %3 '%4' %5", _kind, _c, _u, _uName, _note] call _send;
                };
                // Rank 999 (no wanted word) still beats 1000, so the first allowed class is the fallback.
                if (_bad isEqualTo [] && {_rank < _bestRank}) then { _bestRank = _rank; _best = [_c, _u, _uName] };
            };
        } forEach _cands;
        private _how = ["by wanted word", "no wanted word matched, first allowed class"] select (_bestRank >= 999);
        if (_override isNotEqualTo "") then {
            private _u = getText (configFile >> "CfgVehicles" >> _override >> "uniformClass");
            if (_u isNotEqualTo "" && {isClass (configFile >> "CfgWeapons" >> _u)}) then {
                _best = [_override, _u, getText (configFile >> "CfgWeapons" >> _u >> "displayName")];
                _how = "override";
            } else {
                format ["outfit %1: override %2 has no valid uniformClass, ignored", _kind, _override] call _send;
            };
        };
        format ["outfit %1: %2 unit classes, chose %3 (%4)", _kind, count _cands, [_best, "nothing"] select (_best isEqualTo []), _how] call _send;
        _best
    };

    private _outfits = createHashMap;
    _outfits set ["us", ["us", ["vn_b_men_army_", "vn_b_men_sog_"],
        ["og-107", "og107", "og 107", "olive drab", "olive", " od ", "fatigue", "utility", "jungle"],
        ["tiger", "camo", "erdl", "stripe", "leaf", "lizard", "duck", "spot", "pattern", "black", "khaki", "pilot",
         "flight", "tank", "shirtless", "t-shirt", "tshirt", "undershirt", "nude", "sweat"], _usOverride] call _pick];
    _outfits set ["vn", ["vn", ["vn_c_men_"],
        ["black", "dark", "peasant", "farmer", "pajama", "ba ba"],
        ["print", "stripe", "check", "plaid", "floral", "white", "shirtless", "t-shirt", "tshirt", "tank", "jacket",
         "red", "blue", "yellow", "nude", "camo"], _vnOverride] call _pick];
    _outfits set ["nva", ["nva", ["vn_o_men_nva_"],
        ["khaki", "olive", "green"],
        ["camo", "tiger", "stripe", "leaf", "pattern", "black", "shirtless", "t-shirt", "tshirt", "undershirt", "pilot",
         "flight", "tank", "nude", "dac cong", "sapper", "swimmer"], _nvaOverride] call _pick];

    // A dry spot 30 m from the player, the man facing south; the player stays behind the camera.
    private _start = getPosATL _me;
    private _spot = [];
    {
        private _p = _start getPos [30, _x];
        if (!surfaceIsWater _p && {!surfaceIsWater (_p getPos [4, 0])} && {!surfaceIsWater (_p getPos [3, 180])}) exitWith { _spot = _p };
    } forEach [0, 90, 270, 45, 315, 135, 225, 180];
    if (_spot isEqualTo []) then { _spot = _start getPos [6, 0] };
    _spot set [2, 0];
    _me setPosATL (_spot getPos [25, 180]);
    _me setDir 0;

    { hideObject _x } forEach (nearestTerrainObjects [_spot, [], 40, false]);
    setTerrainGrid 50;

    // The man, stripped to his uniform; dressed per set below.
    private _man = createAgent ["C_man_1", _spot, [], 0, "CAN_COLLIDE"];
    _man setPosATL _spot;
    _man setDir 180;
    _man disableAI "ALL";
    _man allowDamage false;
    private _strip = {
        removeAllWeapons _this;
        removeAllItems _this;
        removeAllAssignedItems _this;
        removeVest _this;
        removeBackpack _this;
        removeHeadgear _this;
        removeGoggles _this;
    };
    _man call _strip;
    _man switchMove "AmovPercMstpSnonWnonDnon";
    _man setMimic "neutral";
    sleep 4;

    // The camera: 1.5 m in front of a point 5 cm above the head bone, level with it, FOV 0.24, no DOF, no HUD.
    private _camFov = 0.24;
    private _aim = _man modelToWorldVisual ((_man selectionPosition "head") vectorAdd [0, 0, 0.05]);
    private _eye = (_aim getPos [1.5, 180]);
    _eye set [2, _aim select 2];
    private _cam = "camera" camCreate _eye;
    _cam cameraEffect ["internal", "back"];
    _cam camSetPos _eye;
    _cam camSetTarget _aim;
    _cam camSetFov _camFov;
    _cam camSetFocus [-1, -1];
    _cam camCommit 0;
    showCinemaBorder false;
    showHUD false;
    showChat false;

    // The wall: flat light-grey panels 3 m north of the man, two back to back so either face shows, stacked until the
    // top is 4 m above the camera so no terrain or sky shows above it.
    private _tex = "#(argb,8,8,3)color(0.82,0.81,0.78,1)";
    private _wallPos = _spot getPos [3, 0];
    private _wantTop = (_eye select 2) + 4;
    private _wallInfo = "";
    private _wallTop = 0;
    if (isClass (configFile >> "CfgVehicles" >> "UserTexture10m_F")) then {
        private _probe = createVehicleLocal ["UserTexture10m_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
        private _bb = boundingBoxReal _probe;
        deleteVehicle _probe;
        private _h = (((_bb select 1) select 2) - ((_bb select 0) select 2)) max 1;
        private _rows = 0;
        while { _rows < 12 && {_wallTop < _wantTop} } do {
            {
                private _w = createVehicleLocal ["UserTexture10m_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
                _w setDir _x;
                _w setPosATL (_wallPos vectorAdd [0, 0, -2 + _rows * (_h - 0.05)]);
                _w setObjectTexture [0, _tex];
                _wallTop = _wallTop max ((_w modelToWorld [0, 0, (_bb select 1) select 2]) select 2);
            } forEach [0, 180];
            _rows = _rows + 1;
        };
        _wallInfo = format ["UserTexture10m_F %1 high x2 (panel %2 m)", _rows, _h toFixed 2];
    } else {
        // 1 m panels, 5 wide, from 0.5 m up to 4 m above the camera.
        private _rows = ceil (_wantTop - 0.5);
        for "_i" from -2 to 2 do {
            for "_j" from 0 to (_rows - 1) do {
                {
                    private _w = createVehicleLocal ["UserTexture1m_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
                    _w setDir _x;
                    _w setPosATL ((_wallPos getPos [_i, 90]) vectorAdd [0, 0, 0.5 + _j]);
                    _w setObjectTexture [0, _tex];
                } forEach [0, 180];
            };
        };
        _wallTop = 0.5 + _rows;
        _wallInfo = format ["UserTexture1m_F 5 x %1 x2", _rows];
    };
    format ["studio at %1 (%2 m from the start), wall %3, top at %4 m (wanted %5 m), unit %6", [_spot] call RW_fnc_posToGrid,
        round (_start distance2D _spot), _wallInfo, _wallTop toFixed 2, _wantTop toFixed 2, typeOf _man] call _send;
    format ["camera at %1 m height, aim at %2 m (head bone + 0.05), distance %3 m, FOV %4; image size %5 x %6", (_eye select 2) toFixed 2,
        (_aim select 2) toFixed 2, (_eye distance _aim) toFixed 2, _camFov, getResolution select 0, getResolution select 1] call _send;
    sleep 3;

    // The shots: every face in its plain outfit, then every Vietnamese face again in the NVA uniform.
    // Each is [face, outfit, file suffix]; the outfit is us for rtbf_cc_us_*, else vn.
    private _shots = _faces apply { [_x, ["vn", "us"] select ((toLower _x) find "rtbf_cc_us_" == 0), ""] };
    _shots append ((_shots select { (_x select 1) == "vn" }) apply { [_x select 0, "nva", "_uniform"] });
    private _taken = 0;
    private _set = "";
    private _kind = "";
    {
        _x params ["_face", "_faceKind", "_suffix"];
        // The set: the face class without rtbf_cc_ and its number.
        private _short = (toLower _face) select [8];
        private _parts = _short splitString "_";
        if (count _parts > 1 && {(parseNumber (_parts select (count _parts - 1))) > 0}) then { _parts deleteAt (count _parts - 1) };
        private _faceSet = _parts joinString "_";
        private _o = _outfits get _faceKind;
        private _wait = 2.5;
        if (_faceKind isNotEqualTo _kind) then {
            _kind = _faceKind;
            if (_o isNotEqualTo []) then { _man forceAddUniform (_o select 1) };
            _man call _strip;
            _man switchMove "AmovPercMstpSnonWnonDnon";
            _wait = 6;
        };
        if (_faceSet + _kind isNotEqualTo _set) then {
            _set = _faceSet + _kind;
            format ["set %1: unit %2 uniform %3 '%4' (outfit %5)", _faceSet, [_o param [0, "none"], "none"] select (_o isEqualTo []),
                uniform _man, getText (configFile >> "CfgWeapons" >> uniform _man >> "displayName"), _kind] call _send;
        };
        if (_kind == "nva" && {_o isEqualTo []}) then {
            // No NVA class found: do not shoot him in the previous set's clothes.
            format ["portrait %1 failed: no NVA uniform class (%2 shot skipped)", _face, _suffix] call _send;
        } else {
            _man setFace _face;
            _man setMimic "neutral";
            _man setDir 180;
            sleep ([_wait, 6] select (_forEachIndex == 0));
            if ((toLower face _man) isNotEqualTo (toLower _face)) then {
                format ["portrait %1 failed: the man has face '%2'", _face, face _man] call _send;
            } else {
                private _file = format ["rw_portrait_%1%2.png", _face, _suffix];
                screenshot _file;
                sleep 1.5;
                screenshot format ["rw_portrait_%1%2_alt.png", _face, _suffix];
                sleep 0.7;
                _taken = _taken + 1;
                format ["portrait %1 %2", _face, _file] call _send;
            };
        };
    } forEach _shots;

    _cam cameraEffect ["terminate", "back"];
    camDestroy _cam;
    showHUD true;
    showChat true;
    deleteVehicle _man;
    [[_taken, count _shots], {
        params ["_n", "_total"];
        diag_log text format ["RWT PROBE portraits: %1 of %2 taken", _n, _total];
        missionNamespace setVariable ["RWP_portraitsDone", true];
    }] remoteExec ["call", 2];
};

missionNamespace setVariable ["RWP_portraitsDone", false];
[[_faces, player, _usOverride, _vnOverride, _nvaOverride], _studio] remoteExec ["spawn", player];
private _t = time;
private _vnFaces = { (toLower _x) find "rtbf_cc_us_" != 0 } count _faces;
private _limit = 180 + 6 * (count _faces + _vnFaces);
waitUntil { sleep 2; (missionNamespace getVariable ["RWP_portraitsDone", false]) || {time - _t > _limit} };
if !(missionNamespace getVariable ["RWP_portraitsDone", false]) then {
    format ["no answer from the client after %1 s", _limit] call _log;
    format ["portraits: unknown of %1 taken (the client did not finish)", count _faces + _vnFaces] call _log;
};
"done" call _log;
