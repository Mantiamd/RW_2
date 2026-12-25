/*
    True when a resident should be asleep at _time (hours, as dayTime). Each resident wakes _wakeAt hours after sunrise
    and goes to bed _bedAt hours after sunset, so the offsets spread the village instead of moving it in one second.
    A bed time past 24 never comes: he stays up until midnight, when the new day has not reached his wake time yet.
*/
params [["_time", 0, [0]], ["_sunrise", 6, [0]], ["_sunset", 18, [0]], ["_wakeAt", 0, [0]], ["_bedAt", 0, [0]]];

(_time < (_sunrise + _wakeAt)) || {_time >= (_sunset + _bedAt)}
