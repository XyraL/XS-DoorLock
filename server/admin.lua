local function admin(src)
    return Framework.IsAdmin(src)
end

local function log(src, text)
    print(('^5[XS-DoorLock]^0 %s (%s) %s'):format(GetPlayerName(src) or 'console', tostring(src), text))
end

local function lists()
    return { doors = Doors.AdminList(), buildings = Doors.BuildingList() }
end

local function serverName()
    local name = GetConvar('sv_projectName', '')
    if name == '' then name = GetConvar('sv_hostname', '') end
    name = name:gsub('%^%d', '')
    return name ~= '' and name:sub(1, 40) or 'XS DoorLock'
end

lib.callback.register('XS-DoorLock:admin:open', function(src)
    if not admin(src) then return false end

    local data = lists()
    data.me = { name = GetPlayerName(src), character = Framework.GetName(src) }
    data.server = serverName()
    data.jobs = Framework.Jobs()
    data.gangs = Framework.Gangs()
    data.locks = {}
    for id, lock in pairs(Config.Locks) do
        data.locks[id] = { pickable = lock.pickable, strict = lock.strict, device = lock.device }
    end
    if data.locks.button and not data.locks.button.device then data.locks.button.device = 'v_corp_cd_intercom' end
    data.defaults = {
        reach = Config.Interact.defaultReach,
        lockoutTries = Config.Codes.lockoutTries,
        lockoutSeconds = Config.Codes.lockoutSeconds,
        keypadMin = Config.Codes.keypadMin,
        keypadMax = Config.Codes.keypadMax,
        padlockDigits = Config.Codes.padlockDigits,
    }
    data.items = {
        key = Config.Items.key,
        keycard = Config.Items.keycard,
        keyExists = Inv.Exists(Config.Items.key),
        keycardExists = Inv.Exists(Config.Items.keycard),
        inventory = Inv.name,
    }
    return data
end)

lib.callback.register('XS-DoorLock:admin:refresh', function(src)
    if not admin(src) then return false end
    return lists()
end)

lib.callback.register('XS-DoorLock:admin:saveDoor', function(src, input)
    if not admin(src) then return { ok = false, error = 'No access.' } end

    local id = type(input) == 'table' and tonumber(input.id) or nil
    local existing = id and Doors.Get(id) or nil
    if id and not existing then return { ok = false, error = 'That door was deleted by someone else.' } end

    local clean, err = Doors.Clean(input, existing)
    if not clean then return { ok = false, error = err } end
    if type(input.device) == 'table' and not clean.device then
        return { ok = false, error = 'The wall device is too far from the door. Move it closer.' }
    end

    local saved
    if existing then
        saved = Doors.Update(id, clean)
        log(src, ('saved door %d %s'):format(id, clean.name))
    else
        saved = Doors.Create(clean)
        if saved then log(src, ('added door %d %s'):format(saved.id, clean.name)) end
    end

    if not saved then return { ok = false, error = 'The database did not take it. Check the server console.' } end
    return { ok = true, door = Doors.Admin(saved) }
end)

lib.callback.register('XS-DoorLock:admin:deleteDoor', function(src, id)
    if not admin(src) then return { ok = false } end
    local door = Doors.Get(id)
    if not door then return { ok = false, error = 'Already gone.' } end
    Doors.Delete(door.id)
    log(src, ('deleted door %d %s'):format(door.id, door.name))
    return { ok = true }
end)

lib.callback.register('XS-DoorLock:admin:setState', function(src, id, locked)
    if not admin(src) then return { ok = false } end
    local door = Doors.Get(id)
    if not door then return { ok = false } end
    Doors.SetState(door.id, locked == true, src, 'admin')
    return { ok = true, locked = door.state }
end)

lib.callback.register('XS-DoorLock:admin:building', function(src, action, payload)
    if not admin(src) then return { ok = false } end
    payload = type(payload) == 'table' and payload or {}

    local building
    if action == 'create' then
        building = Doors.CreateBuilding(payload.name)
        if not building then return { ok = false, error = 'Give the building a name.' } end
        log(src, ('added building %d %s'):format(building.id, building.name))
    elseif action == 'rename' then
        building = Doors.RenameBuilding(tonumber(payload.id), payload.name)
        if not building then return { ok = false, error = 'Give the building a name.' } end
    elseif action == 'recode' then
        building = Doors.RecodeBuilding(tonumber(payload.id))
        if not building then return { ok = false } end
        log(src, ('re-coded the cards for building %d %s'):format(building.id, building.name))
    elseif action == 'delete' then
        local id = tonumber(payload.id)
        local name = Doors.buildings[id] and Doors.buildings[id].name or '?'
        if not Doors.DeleteBuilding(id, payload.withDoors == true) then return { ok = false } end
        log(src, ('deleted building %s %s%s'):format(tostring(id), name, payload.withDoors and ' and its doors' or ''))
    else
        return { ok = false }
    end

    local out = lists()
    out.ok = true
    out.building = building and { id = building.id, name = building.name, lockVersion = building.lockVersion } or nil
    return out
end)

lib.callback.register('XS-DoorLock:admin:players', function(src)
    if not admin(src) then return {} end
    return Framework.OnlinePlayers()
end)

lib.callback.register('XS-DoorLock:admin:search', function(src, query)
    if not admin(src) then return {} end
    return Framework.SearchCharacters(query)
end)

lib.callback.register('XS-DoorLock:admin:give', function(src, kind, id, target)
    if not admin(src) then return { ok = false } end

    target = target == 'me' and src or tonumber(target)
    if not target or not GetPlayerName(target) then return { ok = false, error = 'That player is not online.' } end

    local ok
    if kind == 'buildingCard' then
        local building = Doors.buildings[tonumber(id) or -1]
        if not building then return { ok = false, error = 'No such building.' } end
        ok = Keys.GiveBuildingCard(target, building)
        if ok then log(src, ('gave a %s card to %s'):format(building.name, GetPlayerName(target))) end
    else
        local door = Doors.Get(id)
        if not door then return { ok = false, error = 'No such door.' } end
        if kind == 'key' then
            ok = Keys.GiveKey(target, door)
        elseif kind == 'card' then
            ok = Keys.GiveCard(target, door)
        end
        if ok then log(src, ('gave a %s %s to %s'):format(door.name, kind, GetPlayerName(target))) end
    end

    if not ok then return { ok = false, error = 'It did not fit in their pockets, or the item is missing from your inventory.' } end
    return { ok = true, doors = Doors.AdminList() }
end)

lib.callback.register('XS-DoorLock:admin:changeLock', function(src, id)
    if not admin(src) then return { ok = false } end
    local door = Doors.Get(id)
    if not door then return { ok = false } end
    Keys.ChangeLock(door)
    log(src, ('changed the lock on door %d %s'):format(door.id, door.name))
    return { ok = true, door = Doors.Admin(door) }
end)

lib.callback.register('XS-DoorLock:admin:bulk', function(src, payload)
    if not admin(src) then return { ok = false } end
    if type(payload) ~= 'table' or type(payload.doors) ~= 'table' then return { ok = false, error = 'Nothing picked.' } end

    local buildingId = tonumber(payload.building)
    if not buildingId and type(payload.newBuilding) == 'string' then
        local building = Doors.CreateBuilding(payload.newBuilding)
        buildingId = building and building.id or nil
    end

    local template = type(payload.template) == 'table' and payload.template or {}
    local created, failed = 0, {}

    for i, found in ipairs(payload.doors) do
        if i > 200 then break end
        local input = {}
        for k, v in pairs(template) do input[k] = v end
        input.name = found.name
        input.type = found.type
        input.entities = found.entities
        input.center = found.center
        input.building = buildingId

        local clean, err = Doors.Clean(input, nil)
        if clean and Doors.Create(clean) then
            created = created + 1
        else
            failed[#failed + 1] = ('%s: %s'):format(tostring(found.name), err or 'database')
        end
    end

    log(src, ('added %d scanned door%s'):format(created, created == 1 and '' or 's'))
    local out = lists()
    out.ok = created > 0
    out.created = created
    out.failed = failed
    out.building = buildingId
    return out
end)

lib.callback.register('XS-DoorLock:admin:copy', function(src, fromId, toIds, parts)
    if not admin(src) then return { ok = false } end
    local from = Doors.Get(fromId)
    if not from or type(toIds) ~= 'table' then return { ok = false } end
    parts = type(parts) == 'table' and parts or {}

    local copied = 0
    for _, id in ipairs(toIds) do
        local door = Doors.Get(id)
        if door and door.id ~= from.id then
            local input = Doors.Admin(door)
            if parts.lock then
                input.lock, input.code, input.lockout, input.alarm, input.pickable = from.lock, from.code, from.lockout, from.alarm, from.pickable
            end
            if parts.access then
                input.access, input.onDuty, input.strict = from.access, from.onDuty, from.strict
            end
            if parts.extras then
                input.autoLock, input.sound, input.hidden, input.reach = from.autoLock, from.sound, from.hidden, from.reach
            end
            local clean = Doors.Clean(input, door)
            if clean and Doors.Update(door.id, clean) then copied = copied + 1 end
        end
    end

    log(src, ('copied door %d settings to %d door%s'):format(from.id, copied, copied == 1 and '' or 's'))
    local out = lists()
    out.ok = true
    out.copied = copied
    return out
end)
