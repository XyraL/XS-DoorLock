ClientDoors = { list = {}, near = {} }

local turning = {}
local latching = {}

local function hashFor(id, i)
    return joaat(('xs_doorlock_%d_%d'):format(id, i))
end

local function typeOf(door)
    return DoorTypes[door.type] or DoorTypes.single
end

local function shut(hash)
    return DidHit(IsDoorClosed(hash))
end

local function ajar(door)
    for _, hash in ipairs(door.hashes or {}) do
        if not shut(hash) then return true end
    end
    return false
end

local function watchLatch(door)
    door.latch, door.latchSound = nil, nil
    if door.state and door.hashes and #door.hashes > 0 then
        door.latch = {}
        latching[door.id] = door
    else
        latching[door.id] = nil
    end
end

local function unregister(door)
    for _, hash in ipairs(door.hashes or {}) do
        if IsDoorRegisteredWithSystem(hash) then RemoveDoorFromSystem(hash) end
    end
    door.hashes = nil

    if door.object and DoesEntityExist(door.object) then
        FreezeEntityPosition(door.object, false)
    end
    door.object = nil
    turning[door.id] = nil
    latching[door.id] = nil
end

local function applyState(door)
    local t = typeOf(door)

    if t.turn then
        turning[door.id] = door
        return
    end

    for _, hash in ipairs(door.hashes or {}) do
        DoorSystemSetDoorState(hash, door.state and 1 or 0, false, false)
        if t.auto then
            DoorSystemSetHoldOpen(hash, door.holdOpen == true and not door.state)
        end
    end
    watchLatch(door)
end

local function register(door)
    local t = typeOf(door)
    if t.turn then
        turning[door.id] = door
        return
    end

    door.hashes = {}
    for i, e in ipairs(door.entities or {}) do
        local hash = hashFor(door.id, i)
        if not IsDoorRegisteredWithSystem(hash) then
            AddDoorToSystem(hash, e.model, e.x, e.y, e.z, false, false, false)
        end
        door.hashes[i] = hash

        DoorSystemSetAutomaticRate(hash, door.rate or (t.auto and Config.Doors.autoRate or Config.Doors.swingRate), false, false)
        DoorSystemSetDoorState(hash, 4, false, false)
        DoorSystemSetDoorState(hash, door.state and 1 or 0, false, false)
        if t.auto then
            DoorSystemSetHoldOpen(hash, door.holdOpen == true and not door.state)
        end
    end
    watchLatch(door)
end

local function point(door)
    local p = door.device or door.center
    return vector3(p.x, p.y, p.z)
end

function ClientDoors.Point(door)
    return point(door)
end

function ClientDoors.Put(door)
    local old = ClientDoors.list[door.id]
    if old then unregister(old) end

    ClientDoors.list[door.id] = door
    register(door)

    Devices.Refresh(door.id)
    Interact.Refresh()
end

function ClientDoors.Remove(id)
    local door = ClientDoors.list[id]
    if not door then return end
    unregister(door)
    ClientDoors.list[id] = nil
    Devices.Refresh(id)
    Interact.Refresh()
end

function ClientDoors.Reset(list)
    for _, door in pairs(ClientDoors.list) do unregister(door) end
    ClientDoors.list = {}

    for _, door in ipairs(list or {}) do
        ClientDoors.list[door.id] = door
        register(door)
    end

    Devices.Refresh()
    Interact.Refresh()
end

function ClientDoors.SetState(id, locked, src, via)
    local door = ClientDoors.list[id]
    if not door then return end

    local changed = door.state ~= locked
    local open = locked and not typeOf(door).auto and ajar(door)
    door.state = locked
    applyState(door)

    if changed or via == 'admin' then
        if open then door.latchSound = true else Sounds.ForState(door, locked) end
    end
    Interact.StateChanged(door, src, via)
    if Admin and Admin.open then Ui.Send('console:state', { id = id, locked = locked }) end
end

function ClientDoors.Cleanup()
    for _, door in pairs(ClientDoors.list) do unregister(door) end
end

function ClientDoors.FindByEntity(entity)
    if not entity or entity == 0 or not DoesEntityExist(entity) then return nil end
    local model = GetEntityModel(entity)
    local at = GetEntityCoords(entity)

    for id, door in pairs(ClientDoors.list) do
        for _, e in ipairs(door.entities or {}) do
            if e.model == model and #(at - vector3(e.x, e.y, e.z)) < 0.6 then return id end
        end
    end
    return nil
end

local function stepTurn(door, dt)
    local e = door.entities and door.entities[1]
    if not e then return end

    local obj = door.object
    if not obj or not DoesEntityExist(obj) then
        obj = GetClosestObjectOfType(e.x, e.y, e.z, 2.0, e.model, false, false, false)
        if not obj or obj == 0 then return end
        door.object = obj
        FreezeEntityPosition(obj, true)
        door.turnNow = door.state and 0.0 or (door.angle or typeOf(door).angle or 0.0)
        door.turnShown = nil
    end

    local target = door.state and 0.0 or (door.angle or typeOf(door).angle or 0.0)
    door.turnNow = door.turnNow or target

    if door.turnNow ~= target then
        local step = 32.0 * (door.rate or 1.0) * dt
        if math.abs(target - door.turnNow) <= step then
            door.turnNow = target
        else
            door.turnNow = door.turnNow + (target > door.turnNow and step or -step)
        end
    end

    if door.turnShown ~= door.turnNow then
        if door.type == 'barrier' then
            SetEntityRotation(obj, door.turnNow, 0.0, e.h or 0.0, 2, true)
        else
            SetEntityHeading(obj, ((e.h or 0.0) + door.turnNow) % 360)
        end
        door.turnShown = door.turnNow
    end
end

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local here = GetEntityCoords(ped)
        local near = {}

        for _, door in pairs(ClientDoors.list) do
            local c = door.center
            local dist = #(here - vector3(c.x, c.y, c.z))
            door.distance = dist
            if dist <= 40.0 then near[#near + 1] = door end
            if dist > 120.0 and door.object then door.object = nil end
        end

        table.sort(near, function(a, b) return a.distance < b.distance end)
        ClientDoors.near = near
        Devices.Tick(here)
        Wait(500)
    end
end)

CreateThread(function()
    while true do
        local busy = false
        for id, door in pairs(latching) do
            if ClientDoors.list[id] ~= door or not door.state or not door.hashes then
                latching[id] = nil
            elseif (door.distance or 0) <= 80.0 then
                busy = true
                local done = true
                for i, hash in ipairs(door.hashes) do
                    if door.latch[i] == 'held' then
                        DoorSystemSetDoorState(hash, 1, false, false)
                        door.latch[i] = 'done'
                    elseif door.latch[i] ~= 'done' and shut(hash) then
                        DoorSystemSetDoorState(hash, 4, false, false)
                        door.latch[i] = 'held'
                    end
                    if door.latch[i] ~= 'done' then done = false end
                end
                if done then
                    latching[id] = nil
                    if door.latchSound then
                        door.latchSound = nil
                        Sounds.ForState(door, true)
                    end
                end
            end
        end
        Wait(busy and 0 or 250)
    end
end)

CreateThread(function()
    while true do
        local busy = false
        local dt = GetFrameTime()
        for _, door in pairs(turning) do
            if door.distance and door.distance < 100.0 then
                busy = true
                stepTurn(door, dt)
            end
        end
        Wait(busy and 0 or 500)
    end
end)
