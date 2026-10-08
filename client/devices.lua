Devices = { spawned = {} }

local SPAWN_RANGE = 60.0
local loading = {}

local function delete(id)
    local obj = Devices.spawned[id]
    if obj and DoesEntityExist(obj) then DeleteEntity(obj) end
    Devices.spawned[id] = nil
end

local function spawn(door)
    local d = door.device
    if not d or not d.model or loading[door.id] then return end

    local hash = joaat(d.model)
    if not IsModelInCdimage(hash) then
        if not door.deviceWarned then
            door.deviceWarned = true
            print(('^3[XS-DoorLock]^0 the device prop %s for door %d is not in the game files.'):format(d.model, door.id))
        end
        return
    end

    loading[door.id] = true
    CreateThread(function()
        RequestModel(hash)
        local waited = 0
        while not HasModelLoaded(hash) and waited < 5000 do
            Wait(50)
            waited = waited + 50
        end
        loading[door.id] = nil
        if not HasModelLoaded(hash) then return end

        local current = ClientDoors.list[door.id]
        if current ~= door or Devices.spawned[door.id] then
            SetModelAsNoLongerNeeded(hash)
            return
        end

        local obj = CreateObjectNoOffset(hash, d.x, d.y, d.z, false, false, false)
        SetEntityHeading(obj, d.h or 0.0)
        FreezeEntityPosition(obj, true)
        SetEntityCanBeDamaged(obj, false)
        SetModelAsNoLongerNeeded(hash)
        Devices.spawned[door.id] = obj
    end)
end

function Devices.Refresh(id)
    if id then
        delete(id)
        local door = ClientDoors.list[id]
        if door and door.device and door.distance and door.distance <= SPAWN_RANGE then spawn(door) end
        return
    end

    for doorId in pairs(Devices.spawned) do
        if not ClientDoors.list[doorId] then delete(doorId) end
    end
end

function Devices.Tick(here)
    for id, door in pairs(ClientDoors.list) do
        if door.device then
            local d = door.device
            local dist = #(here - vector3(d.x, d.y, d.z))
            if dist <= SPAWN_RANGE then
                if not Devices.spawned[id] then spawn(door) end
            elseif Devices.spawned[id] and dist > SPAWN_RANGE + 10.0 then
                delete(id)
            end
        elseif Devices.spawned[id] then
            delete(id)
        end
    end
end

function Devices.Clear()
    for id in pairs(Devices.spawned) do delete(id) end
end

function Devices.IsDevice(entity)
    for _, obj in pairs(Devices.spawned) do
        if obj == entity then return true end
    end
    return false
end
