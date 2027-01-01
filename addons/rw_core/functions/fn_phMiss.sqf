/*
    Debug only: logs a photo that missed every Photograph target, as RW_fnc_phShot measured it on the photographer's
    machine. Sent only while RW_photograph_debug is on (a Photograph objective, Intel Turn-In or Home Base with Debug).
    Server only.

    targets: up to 5 objects of a registered class nearby, nearest first, each
        [class, distance m, photo distance m (-1 when not marked as a target), bearing from the eye,
         box points in frame / points, best visibility of any point (0-1), screen position of the centre,
         plants before it (0 in clear view, -1 out of frame or hidden by something else)]
    reason: "far" or "foliage" when a target failed only for that, as the player is told; otherwise empty.
    A photo counts when a marked target is no farther than its photo distance with a point in frame and at least
    0.4 visible, or with no more than 6 plants before it. A camera far from the eye, or a camera bearing unlike the view bearing, means the picture event
    came while another camera was active.
*/
params [
    ["_name", "", [""]],
    ["_grid", "", [""]],
    ["_cameraFromEye", 0, [0]],
    ["_viewBearing", 0, [0]],
    ["_cameraBearing", 0, [0]],
    ["_cameraView", "", [""]],
    ["_weapon", "", [""]],
    ["_fov", 0, [0]],
    ["_ownCamera", true, [true]],
    ["_rejected", [], [[]]],
    ["_targets", [], [[]]],
    ["_reason", "", [""]]
];

if (!isServer) exitWith {};

diag_log format [
    "RW Photograph miss: %1 at grid %2, camera %3 m from the eye, view bearing %4, camera bearing %5, view %6, weapon %7, FOV %8 deg, own camera %9, recon left out %10, targets %11, reason '%12'",
    _name, _grid, _cameraFromEye, _viewBearing, _cameraBearing, _cameraView, _weapon, _fov, _ownCamera, _rejected,
    _targets, _reason
];
