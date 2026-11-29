Doors = { list = {}, buildings = {}, ready = false }

local SOUNDS = { auto = true, bolt = true, maglock = true, click = true, shackle = true, motor = true, none = true }
local timers = {}

local function num(value, lo, hi, default)
    value = tonumber(value)
    if not value or value ~= value then return default end
    if lo and value < lo then value = lo end
    if hi and value > hi then value = hi end
    return value
end

local function round(value, places)
    local m = 10 ^ (places or 3)
    return math.floor((tonumber(value) or 0) * m + 0.5) / m
end

local function str(value, max)
    if type(value) ~= 'string' then return nil end
    value = value:gsub('%c', ''):gsub('^%s+', ''):gsub('%s+$', '')
    if value == '' then return nil end
    return value:sub(1, max or 64)
end

local function point(t, withHeading)
    if type(t) ~= 'table' then return nil end
    local x, y, z = tonumber(t.x), tonumber(t.y), tonumber(t.z)
    if not x or not y or not z then return nil end
    local p = { x = round(x), y = round(y), z = round(z) }
    if withHeading then p.h = round((tonumber(t.h) or 0.0) % 360, 2) end
    return p
end

local function distance(a, b)
    return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2)
end

local function average(list)
    local x, y, z = 0.0, 0.0, 0.0
    for _, p in ipairs(list) do x, y, z = x + p.x, y + p.y, z + p.z end
    local n = math.max(#list, 1)
    return { x = round(x / n), y = round(y / n), z = round(z / n) }
end

local function people(list, kind, max)
    local out, seen = {}, {}
    for _, entry in ipairs(type(list) == 'table' and list or {}) do
        if #out >= max then break end
        if type(entry) == 'table' then
            if kind == 'civilian' then
                local cid = str(entry.citizenid, 24)
                if cid and not seen[cid] then
                    seen[cid] = true
                    out[#out + 1] = { citizenid = cid, name = str(entry.name, 60) or cid }
                end
            else
                local name = str(entry.name, 50)
                if name and not seen[name] then
                    seen[name] = true
                    out[#out + 1] = { name = name, grade = math.floor(num(entry.grade, 0, 99, 0)) }
                end
            end
        end
    end
    return out
end

local function encode(door)
    return json.encode({
        type = door.type, lock = door.lock,
        entities = door.entities, center = door.center, device = door.device,
        access = door.access, onDuty = door.onDuty,
        hidden = door.hidden, pickable = door.pickable, holdOpen = door.holdOpen, strict = door.strict,
        alarm = door.alarm, defaultLocked = door.defaultLocked,
        autoLock = door.autoLock, reach = door.reach, rate = door.rate, angle = door.angle,
        sound = door.sound, lockout = door.lockout, code = door.code,
        lockVersion = door.lockVersion, keysMade = door.keysMade, cardsMade = door.cardsMade,
    })
end

function Doors.Clean(input, existing)
    if type(input) ~= 'table' then return nil, 'Nothing to save.' end

    local door = {}
    door.name = str(input.name, 48) or (existing and existing.name) or 'Door'
    door.type = DoorTypes[input.type] and input.type or (existing and existing.type) or 'single'
    door.lock = LockTypes[input.lock] and input.lock or (existing and existing.lock) or 'button'

    local building = tonumber(input.building)
    door.building = (building and Doors.buildings[building]) and building or nil

    local leaves = DoorTypes[door.type].leaves
    local entities = {}
    for _, e in ipairs(type(input.entities) == 'table' and input.entities or {}) do
        if #entities >= 2 then break end
        local p = point(e, true)
        local model = type(e) == 'table' and tonumber(e.model)
        if p and model then
            p.model = math.floor(model)
            entities[#entities + 1] = p
        end
    end
    if #entities == 0 and existing then entities = existing.entities end
    if #entities < leaves then
        return nil, ('This door type needs %d door%s picked.'):format(leaves, leaves == 1 and '' or 's')
    end
    while #entities > leaves do table.remove(entities) end
    door.entities = entities

    local middle = average(entities)
    local centre = point(input.center)
    door.center = (centre and distance(centre, middle) <= 6.0) and centre or middle

    if type(input.device) == 'table' then
        local p = point(input.device, true)
        local model = str(input.device.model, 64)
        if p and model and model:match('^[%w_]+$') and distance(p, door.center) <= 25.0 then
            p.model = model
            local spin = tonumber(input.device.spin)
            if spin and spin == spin and spin % 360 ~= 0 then p.spin = round(spin % 360, 1) end
            local room = tonumber(input.device.room)
            if room and room == math.floor(room) and room ~= 0 then p.room = math.floor(room) end
            door.device = p
        end
    end

    local access = type(input.access) == 'table' and input.access or {}
    door.access = {
        jobs = people(access.jobs, 'job', 20),
        gangs = people(access.gangs, 'gang', 20),
        civilians = people(access.civilians, 'civilian', 60),
        everyone = access.everyone == true,
    }

    local lockDefaults = Config.Locks[door.lock] or {}
    door.onDuty = input.onDuty == true
    door.hidden = input.hidden == true
    if input.pickable == nil then door.pickable = lockDefaults.pickable == true else door.pickable = input.pickable == true end
    if input.strict == nil then door.strict = lockDefaults.strict == true else door.strict = input.strict == true end
    if not LockTypes.strict[door.lock] then door.strict = false end
    door.holdOpen = input.holdOpen == true
    door.alarm = input.alarm ~= false
    door.defaultLocked = input.defaultLocked ~= false
    door.autoLock = math.floor(num(input.autoLock, 0, 3600, 0))
    door.reach = round(num(input.reach, 0.5, 10.0, Config.Interact.defaultReach or 2.0), 2)
    door.rate = input.rate and round(num(input.rate, 0.1, 20.0, 1.0), 2) or nil
    door.angle = round(num(input.angle, -180, 180, DoorTypes[door.type].angle or 0.0), 1)
    door.sound = SOUNDS[input.sound] and input.sound or 'auto'

    local lockout = type(input.lockout) == 'table' and input.lockout or {}
    door.lockout = {
        tries = math.floor(num(lockout.tries, 1, 10, Config.Codes.lockoutTries)),
        seconds = math.floor(num(lockout.seconds, 5, 3600, Config.Codes.lockoutSeconds)),
    }

    if LockTypes.code[door.lock] then
        local code = type(input.code) == 'string' and input.code:gsub('%D', '') or ''
        if code == '' and existing and existing.lock == door.lock then code = existing.code or '' end

        if door.lock == 'padlock' then
            if #code ~= Config.Codes.padlockDigits then
                return nil, ('The padlock needs a %d digit combination.'):format(Config.Codes.padlockDigits)
            end
        elseif #code < Config.Codes.keypadMin or #code > Config.Codes.keypadMax then
            return nil, ('The keypad code needs %d to %d digits.'):format(Config.Codes.keypadMin, Config.Codes.keypadMax)
        end
        door.code = code
    end

    door.lockVersion = existing and existing.lockVersion or 1
    door.keysMade = existing and existing.keysMade or 0
    door.cardsMade = existing and existing.cardsMade or 0
    return door
end

function Doors.Public(door)
    return {
        id = door.id, name = door.name, type = door.type, lock = door.lock, building = door.building,
        entities = door.entities, center = door.center, device = door.device,
        hidden = door.hidden, reach = door.reach, pickable = door.pickable, holdOpen = door.holdOpen,
        rate = door.rate, angle = door.angle, sound = door.sound, state = door.state,
        digits = door.lock == 'padlock' and #(door.code or '') or nil,
    }
end

function Doors.Admin(door)
    local out = json.decode(encode(door))
    out.id, out.name, out.building, out.state = door.id, door.name, door.building, door.state
    return out
end

function Doors.PublicList()
    local out = {}
    for _, door in pairs(Doors.list) do out[#out + 1] = Doors.Public(door) end
    return out
end

function Doors.AdminList()
    local out = {}
    for _, door in pairs(Doors.list) do out[#out + 1] = Doors.Admin(door) end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end

function Doors.BuildingList()
    local out = {}
    for _, b in pairs(Doors.buildings) do out[#out + 1] = { id = b.id, name = b.name, lockVersion = b.lockVersion } end
    table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
    return out
end

function Doors.Get(id)
    return Doors.list[tonumber(id) or -1]
end

function Doors.Load()
    Doors.list, Doors.buildings = {}, {}

    for _, row in ipairs(Db.Buildings()) do
        Doors.buildings[row.id] = { id = row.id, name = row.name, lockVersion = tonumber(row.lock_version) or 1 }
    end

    local skipped = 0
    for _, row in ipairs(Db.Doors()) do
        local ok, data = pcall(json.decode, row.data or '')
        if ok and type(data) == 'table' and DoorTypes[data.type] and LockTypes[data.lock] and type(data.entities) == 'table' and data.center then
            data.id = row.id
            data.name = row.name
            data.building = row.building_id and Doors.buildings[row.building_id] and row.building_id or nil
            data.access = data.access or { jobs = {}, gangs = {}, civilians = {}, everyone = false }
            data.lockout = data.lockout or { tries = Config.Codes.lockoutTries, seconds = Config.Codes.lockoutSeconds }
            data.lockVersion = tonumber(data.lockVersion) or 1
            data.keysMade = tonumber(data.keysMade) or 0
            data.cardsMade = tonumber(data.cardsMade) or 0
            data.defaultLocked = data.defaultLocked ~= false

            if Config.Doors.rememberState then
                data.state = Truthy(row.locked)
            else
                data.state = data.defaultLocked
            end
            Doors.list[row.id] = data
        else
            skipped = skipped + 1
        end
    end

    if skipped > 0 then
        print(('^3[XS-DoorLock]^0 %d door%s in the database could not be read and were skipped.'):format(skipped, skipped == 1 and '' or 's'))
    end

    Doors.ready = true
end

function Doors.Count()
    local doors, buildings = 0, 0
    for _ in pairs(Doors.list) do doors = doors + 1 end
    for _ in pairs(Doors.buildings) do buildings = buildings + 1 end
    return doors, buildings
end

local function broadcast(door)
    TriggerClientEvent('XS-DoorLock:client:door', -1, door.id, Doors.Public(door))
end

function Doors.Persist(door)
    Db.UpdateDoor(door.id, door.building, door.name, encode(door), door.state)
end

function Doors.Create(clean)
    clean.state = clean.defaultLocked
    local id = Db.InsertDoor(clean.building, clean.name, encode(clean), clean.state)
    if not id then return nil end
    clean.id = id
    Doors.list[id] = clean
    broadcast(clean)
    return clean
end

function Doors.Update(id, clean)
    local old = Doors.list[id]
    if not old then return nil end
    clean.id = id
    clean.state = old.state
    Doors.list[id] = clean
    Doors.Persist(clean)
    broadcast(clean)
    return clean
end

function Doors.Delete(id)
    if not Doors.list[id] then return false end
    Db.DeleteDoor(id)
    Doors.list[id] = nil
    timers[id] = nil
    TriggerClientEvent('XS-DoorLock:client:door', -1, id, nil)
    return true
end

function Doors.SetState(id, locked, src, via)
    local door = Doors.list[id]
    if not door then return false end

    locked = locked == true
    door.state = locked
    timers[id] = (timers[id] or 0) + 1

    TriggerClientEvent('XS-DoorLock:client:state', -1, id, locked, src or 0, via or 'script')
    if Config.Doors.rememberState then Db.SaveState(id, locked) end

    if not locked and (door.autoLock or 0) > 0 then
        local token = timers[id]
        SetTimeout(door.autoLock * 1000, function()
            local current = Doors.list[id]
            if current and timers[id] == token and not current.state then
                Doors.SetState(id, true, nil, 'auto')
            end
        end)
    end

    TriggerEvent('XS-DoorLock:stateChanged', id, locked, src, via)
    return true
end

function Doors.CreateBuilding(name)
    name = str(name, 48)
    if not name then return nil end
    local id = Db.InsertBuilding(name)
    if not id then return nil end
    Doors.buildings[id] = { id = id, name = name, lockVersion = 1 }
    return Doors.buildings[id]
end

function Doors.RenameBuilding(id, name)
    local building = Doors.buildings[id]
    name = str(name, 48)
    if not building or not name then return nil end
    building.name = name
    Db.UpdateBuilding(building)
    return building
end

function Doors.RecodeBuilding(id)
    local building = Doors.buildings[id]
    if not building then return nil end
    building.lockVersion = building.lockVersion + 1
    Db.UpdateBuilding(building)
    return building
end

function Doors.DeleteBuilding(id, withDoors)
    if not Doors.buildings[id] then return false end
    for doorId, door in pairs(Doors.list) do
        if door.building == id then
            if withDoors then
                Doors.Delete(doorId)
            else
                door.building = nil
                Doors.Persist(door)
                broadcast(door)
            end
        end
    end
    Db.DeleteBuilding(id)
    Doors.buildings[id] = nil
    return true
end

function Doors.Point(door)
    return door.device or door.center
end
