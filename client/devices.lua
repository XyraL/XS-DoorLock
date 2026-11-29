Devices = { spawned = {} }

local SPAWN_RANGE = 60.0
local loading = {}
local settled = {}
local lastInterior

function Devices.IsFlat(hash)
    local min, max = GetModelDimensions(hash)
    if not min or not max then return false end
    local sx, sy, sz = max.x - min.x, max.y - min.y, max.z - min.z
    return sz < sx * 0.7 and sz < sy * 0.7, min, max
end

function Devices.Pose(hash, x, y, z, h, spin)
    local flat, min, max = Devices.IsFlat(hash)
    if not flat then return vector3(x, y, z), nil end

    local rh, rs = math.rad(h or 0.0), math.rad(spin or 0.0)
    local fx, fy = -math.sin(rh), math.cos(rh)
    local s, c = math.sin(rs), math.cos(rs)
    local up = vector3(fy * s, -fx * s, c)
    local right = vector3(-c * fy, c * fx, s)
    local cx, cy = (min.x + max.x) / 2, (min.y + max.y) / 2
    local at = vector3(x, y, z) + vector3(fx, fy, 0.0) * -min.z - right * cx - up * cy

    local pitch = math.deg(math.asin(math.max(-1.0, math.min(1.0, c))))
    local roll, yaw
    if math.abs(c) > 0.9999 then
        roll, yaw = 0.0, math.deg(math.atan(right.y, right.x))
    else
        roll, yaw = math.deg(math.atan(-s, 0.0)), math.deg(math.atan(-up.x, up.y))
    end
    return at, vector3(pitch, roll, yaw)
end

local function settle(obj, room)
    local at = GetEntityCoords(obj)
    local interior = GetInteriorAtCoords(at.x, at.y, at.z)
    if interior == 0 then return true end
    if not IsInteriorReady(interior) then return false end
    SetEntityCoordsNoOffset(obj, at.x, at.y, at.z, false, false, false)
    if room and room ~= 0 then ForceRoomForEntity(obj, interior, room) end
    return true
end

local function delete(id)
    local obj = Devices.spawned[id]
    if obj and DoesEntityExist(obj) then DeleteEntity(obj) end
    Devices.spawned[id] = nil
    settled[id] = nil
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

        local at, rot = Devices.Pose(hash, d.x, d.y, d.z, d.h, d.spin)
        local obj = CreateObjectNoOffset(hash, at.x, at.y, at.z, false, false, false)
        if rot then
            SetEntityRotation(obj, rot.x, rot.y, rot.z, 2, true)
        else
            SetEntityHeading(obj, d.h or 0.0)
        end
        FreezeEntityPosition(obj, true)
        SetEntityCanBeDamaged(obj, false)
        SetModelAsNoLongerNeeded(hash)
        Devices.spawned[door.id] = obj
        settled[door.id] = settle(obj, d.room)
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
    local inside = GetInteriorFromEntity(PlayerPedId())
    if inside ~= lastInterior then
        lastInterior = inside
        settled = {}
    end

    for id, door in pairs(ClientDoors.list) do
        if door.device then
            local d = door.device
            local dist = #(here - vector3(d.x, d.y, d.z))
            if dist <= SPAWN_RANGE then
                local obj = Devices.spawned[id]
                if not obj then
                    spawn(door)
                elseif not settled[id] and DoesEntityExist(obj) then
                    settled[id] = settle(obj, d.room)
                end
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
