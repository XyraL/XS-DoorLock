LockTypes = {
    order = { 'key', 'keycard', 'keypad', 'padlock', 'fingerprint', 'eye', 'button' },
    code = { keypad = true, padlock = true },
    item = { key = 'key', keycard = 'keycard' },
    strict = { key = true, keycard = true, keypad = true, padlock = true },
}

for _, id in ipairs(LockTypes.order) do LockTypes[id] = true end

DoorTypes = {
    order = { 'single', 'double', 'sliding', 'doublesliding', 'garage', 'vault', 'barrier' },
    single = { leaves = 1 },
    double = { leaves = 2 },
    sliding = { leaves = 1, auto = true },
    doublesliding = { leaves = 2, auto = true },
    garage = { leaves = 1, auto = true },
    vault = { leaves = 1, turn = 'yaw', angle = -90.0 },
    barrier = { leaves = 1, turn = 'pitch', angle = 80.0 },
}

function LockVerb(lock, locked)
    if lock == 'key' then return Text(locked and 'verb_unlock' or 'verb_lock') end
    if lock == 'padlock' then return Text(locked and 'verb_padlock' or 'verb_padlock_lock') end
    return Text('verb_' .. tostring(lock))
end

function Truthy(value)
    return value == true or value == 1 or value == '1'
end
