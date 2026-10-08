Access = {}

local lockouts = {}
local picks = {}
local lastUse = {}

local function pedCoords(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    return GetEntityCoords(ped)
end

function Access.Near(src, door)
    local at = pedCoords(src)
    if not at then return true end
    local p = Doors.Point(door)
    local dist = #(at - vector3(p.x, p.y, p.z))
    return dist <= (door.reach or 2.0) + 2.5
end

local function throttled(src)
    local now = GetGameTimer()
    if lastUse[src] and now - lastUse[src] < 350 then return true end
    lastUse[src] = now
    return false
end

function Access.OnList(src, door)
    local a = door.access or {}
    if a.everyone then return true end

    local citizenid = Framework.GetCitizenId(src)
    if citizenid then
        for _, c in ipairs(a.civilians or {}) do
            if c.citizenid == citizenid then return true end
        end
    end

    if a.jobs and #a.jobs > 0 then
        local job = Framework.GetJob(src)
        if job then
            for _, j in ipairs(a.jobs) do
                if j.name == job.name and job.grade >= (j.grade or 0) and (not door.onDuty or job.onDuty) then
                    return true
                end
            end
        end
    end

    if a.gangs and #a.gangs > 0 then
        local gang = Framework.GetGang(src)
        if gang then
            for _, g in ipairs(a.gangs) do
                if g.name == gang.name and gang.grade >= (g.grade or 0) then return true end
            end
        end
    end

    return false
end

function Access.Bypass(src)
    return Config.Admin.openAnyDoor == true and Framework.IsAdmin(src) == true
end

function Access.HasList(door)
    local a = door.access or {}
    return a.everyone == true or #(a.jobs or {}) > 0 or #(a.gangs or {}) > 0 or #(a.civilians or {}) > 0
end

function Access.Strict(door)
    return door.strict == true and LockTypes.strict[door.lock] == true
end

local function shutOut(src, door)
    return Access.Strict(door) and Access.HasList(door) and not Access.OnList(src, door) and not Access.Bypass(src)
end

function Access.Carries(src, door, kind)
    local item = Config.Items[kind]
    if not item then return false, false end

    local building = door.building and Doors.buildings[door.building]
    local stale = false

    for _, slot in ipairs(Inv.Slots(src, item)) do
        local m = slot.metadata or {}
        if tonumber(m.door) == door.id then
            if tonumber(m.lock) == door.lockVersion then return true, false end
            stale = true
        elseif kind == 'keycard' and building and tonumber(m.building) == building.id then
            if tonumber(m.lock) == building.lockVersion then return true, false end
            stale = true
        end
    end
    return false, stale
end

local function lockedOut(door)
    local entry = lockouts[door.id]
    if entry and entry.untilTime and entry.untilTime > os.time() then
        return entry.untilTime - os.time()
    end
    return nil
end

local function toggle(src, door, via)
    local locked = not door.state
    Doors.SetState(door.id, locked, src, via)
    return { ok = true, locked = locked, via = via }
end

function Access.Use(src, id)
    local door = Doors.Get(id)
    if not door then return { ok = false, reason = 'door_missing' } end
    if throttled(src) then return { ok = false, reason = 'busy' } end
    if not Access.Near(src, door) then return { ok = false, reason = 'too_far' } end

    local left = lockedOut(door)
    if left then return { ok = false, reason = 'lockout', left = left } end

    if Access.Bypass(src) then return toggle(src, door, 'list') end
    if Access.Strict(door) then
        if shutOut(src, door) then return { ok = false, reason = 'denied_list' } end
    elseif Access.OnList(src, door) then
        return toggle(src, door, 'list')
    end

    local kind = LockTypes.item[door.lock]
    if kind then
        local has, stale = Access.Carries(src, door, kind)
        if has then return toggle(src, door, kind) end
        if kind == 'key' then
            return { ok = false, reason = stale and 'old_key' or 'denied_key' }
        end
        return { ok = false, reason = stale and 'old_card' or 'denied_card' }
    end

    if LockTypes.code[door.lock] then
        return { ok = false, needs = 'code', digits = door.lock == 'padlock' and #(door.code or '') or nil, locked = door.state }
    end

    if door.lock == 'fingerprint' or door.lock == 'eye' then
        return { ok = false, reason = 'denied_scan' }
    end
    return { ok = false, reason = 'denied_list' }
end

function Access.Code(src, id, code)
    local door = Doors.Get(id)
    if not door or not LockTypes.code[door.lock] then return { ok = false, reason = 'door_missing' } end
    if throttled(src) then return { ok = false, reason = 'busy' } end
    if not Access.Near(src, door) then return { ok = false, reason = 'too_far' } end

    if shutOut(src, door) then return { ok = false, reason = 'denied_list' } end

    local left = lockedOut(door)
    if left then return { ok = false, reason = 'lockout', left = left } end

    code = tostring(code or ''):gsub('%D', ''):sub(1, 12)

    if code ~= '' and code == door.code then
        lockouts[door.id] = nil
        return toggle(src, door, 'code')
    end

    local entry = lockouts[door.id] or { tries = 0 }
    entry.tries = entry.tries + 1
    lockouts[door.id] = entry

    local limit = door.lockout and door.lockout.tries or Config.Codes.lockoutTries
    if entry.tries >= limit then
        local seconds = door.lockout and door.lockout.seconds or Config.Codes.lockoutSeconds
        entry.tries = 0
        entry.untilTime = os.time() + seconds

        if door.alarm then
            TriggerClientEvent('XS-DoorLock:client:alarm', -1, door.id, math.min(seconds, 20))
        end
        TriggerEvent('XS-DoorLock:lockedOut', door.id, src, seconds)
        return { ok = false, reason = 'lockout', left = seconds, alarm = door.alarm }
    end

    return { ok = false, reason = 'wrong_code', left = limit - entry.tries }
end

local function bestPick(src)
    local best, bestDef
    for item, def in pairs(Config.Items.lockpicks or {}) do
        if Inv.Has(src, item, 1) then
            if not best or (def.breakChance or 0) < (bestDef.breakChance or 0) then
                best, bestDef = item, def
            end
        end
    end
    return best, bestDef
end

function Access.CanPick(src, door)
    if not door.pickable then return false, 'not_pickable' end
    if not door.state then return false, 'already_open' end
    if not bestPick(src) then return false, 'no_lockpick' end
    return true
end

function Access.PickStart(src, id)
    local door = Doors.Get(id)
    if not door then return { ok = false, reason = 'door_missing' } end
    if not Access.Near(src, door) then return { ok = false, reason = 'too_far' } end

    local ok, reason = Access.CanPick(src, door)
    if not ok then return { ok = false, reason = reason } end

    local item, def = bestPick(src)
    local token = math.random(100000, 999999)
    picks[src] = { id = door.id, item = item, token = token, expires = os.time() + 45 }
    return { ok = true, token = token, difficulty = def.difficulty or { 'easy', 'medium' } }
end

function Access.PickEnd(src, id, token, success)
    local pick = picks[src]
    picks[src] = nil

    local door = Doors.Get(id)
    if not pick or not door or pick.id ~= door.id or pick.token ~= tonumber(token) or pick.expires < os.time() then
        return { ok = false, reason = 'pick_failed' }
    end
    if not Access.Near(src, door) then return { ok = false, reason = 'too_far' } end
    if not door.state then return { ok = false, reason = 'already_open' } end

    if success == true then
        Doors.SetState(door.id, false, src, 'pick')
        TriggerEvent('XS-DoorLock:picked', door.id, src)
        return { ok = true, locked = false, via = 'pick' }
    end

    local def = Config.Items.lockpicks[pick.item] or {}
    if math.random(1, 100) <= (def.breakChance or 0) then
        Inv.Remove(src, pick.item, 1)
        return { ok = false, reason = 'pick_broke', item = pick.item }
    end
    return { ok = false, reason = 'pick_failed' }
end

AddEventHandler('playerDropped', function()
    local src = source
    picks[src] = nil
    lastUse[src] = nil
end)
