// Sites are built by hand with only the keys RW_fnc_dcCut reads.
private _fnc_site = {
    params ["_id", "_status", "_pos", "_radius"];
    createHashMapFromArray [["id", _id], ["status", _status], ["commsPos", _pos], ["commsRadius", _radius]]
};
private _down = ["down", "destroyed", [1000, 1000, 0], 1000] call _fnc_site;
private _standing = ["standing", "engaged", [1000, 1000, 0], 1000] call _fnc_site;

["no sites cut nothing", count ([[1000, 1000, 0], 500, []] call RW_fnc_dcCut), 0] call RW_test_fnc_check;
["a standing site cuts nothing", count ([[1000, 1000, 0], 500, [_standing]] call RW_fnc_dcCut), 0] call RW_test_fnc_check;
["a destroyed site cuts a zone inside it", ([[1500, 1000, 0], 0, [_down]] call RW_fnc_dcCut) getOrDefault ["id", ""], "down"] call RW_test_fnc_check;
["a zone whose edge reaches the comms radius is cut", ([[2400, 1000, 0], 400, [_down]] call RW_fnc_dcCut) getOrDefault ["id", ""], "down"] call RW_test_fnc_check;
["a zone whose edge falls short is not cut", count ([[2500, 1000, 0], 400, [_down]] call RW_fnc_dcCut), 0] call RW_test_fnc_check;
["height is ignored", ([[1000, 1000, 5000], 0, [_down]] call RW_fnc_dcCut) getOrDefault ["id", ""], "down"] call RW_test_fnc_check;
["the destroyed site is found among standing ones", ([[1000, 1000, 0], 0, [_standing, _down]] call RW_fnc_dcCut) getOrDefault ["id", ""], "down"] call RW_test_fnc_check;
