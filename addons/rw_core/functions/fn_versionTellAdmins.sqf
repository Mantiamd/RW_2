/*
    Server only. Shows a version-check line to every logged-in admin, and to the host on a hosted server (the host is
    never a logged-in admin).
*/
params [["_text", "", [""]]];
if (hasInterface) then { systemChat _text };
private _admins = (allPlayers apply { owner _x }) select { admin _x == 2 };
if (_admins isNotEqualTo []) then {
    [_text] remoteExec ["systemChat", _admins];
};
