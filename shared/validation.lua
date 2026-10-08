function ValidateConfig()
    local warnings = {}
    local function warn(text) warnings[#warnings + 1] = text end

    for _, id in ipairs(LockTypes.order) do
        local lock = Config.Locks and Config.Locks[id]
        if type(lock) ~= 'table' then
            warn(('Config.Locks.%s is missing. Doors with that lock use the defaults.'):format(id))
        elseif lock.device ~= false and lock.device ~= nil and (type(lock.device) ~= 'string' or not lock.device:match('^[%w_]+$')) then
            warn(('Config.Locks.%s.device should be a prop name like \'prop_ld_keypad_01\', or false.'):format(id))
        end
    end

    local C = Config.Codes or {}
    if (C.keypadMin or 0) < 1 or (C.keypadMax or 0) < (C.keypadMin or 0) then
        warn('Config.Codes.keypadMin has to be at least 1 and no more than keypadMax.')
    end
    if (C.padlockDigits or 0) < 3 or (C.padlockDigits or 0) > 8 then
        warn('Config.Codes.padlockDigits should be between 3 and 8.')
    end

    for _, key in ipairs({ 'key', 'keycard' }) do
        local item = Config.Items and Config.Items[key]
        if type(item) ~= 'string' or item == '' then
            warn(('Config.Items.%s is empty, so %s doors only open for people on their list.'):format(key, key))
        elseif Inv and Inv.name and not Inv.Exists(item) then
            warn(('The item %s is not in your inventory. Add it from the items folder, or keys and cards will not work.'):format(item))
        end
    end

    if type(Config.Items.lockpicks) ~= 'table' or next(Config.Items.lockpicks) == nil then
        warn('Config.Items.lockpicks is empty, so no lock can be picked.')
    end

    for _, other in ipairs({ 'ox_doorlock', 'qb-doorlock', 'cd_doorlock', 'nui_doorlock' }) do
        if GetResourceState(other) == 'started' then
            warn(('%s is running too. Two door locks on the same doors fight each other, so only set a door up in one of them.'):format(other))
        end
    end

    for _, text in ipairs(warnings) do
        print('^3[XS-DoorLock]^0 ' .. text)
    end
    return warnings
end
