/*
    Server: true when the machine that sent a request may use the test tools. Single player, the host of a hosted
    session and logged-in admins may; other players may not, so the mission can be run on a public server.
    Pass remoteExecutedOwner from the calling function.
*/
params [["_owner", 0, [0]]];

if (!isMultiplayer) exitWith { true };
// Owner 2 is the host's own machine, and 0 means the call did not come over the network.
if (_owner in [0, 2]) exitWith { true };
// Same rule as RW_fnc_dbRequest: logged in, not voted in.
if (admin _owner == 2) exitWith { true };

["RW Test: only an admin can use the test tools."] remoteExec ["systemChat", _owner];
false
