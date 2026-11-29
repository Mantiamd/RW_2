/*
    Server: sends every footprint to the client that asked (remoteExecCall from RW_fnc_initFootprints), so a
    player who joins later sees the prints already on the ground.
*/
if (!isServer || {isNil "RW_ft_store"}) exitWith {};
private _owner = [clientOwner, remoteExecutedOwner] select isRemoteExecuted;
[(keys RW_ft_store) apply { [_x, RW_ft_store get _x] }, []] remoteExecCall ["RW_fnc_ftApply", _owner];
