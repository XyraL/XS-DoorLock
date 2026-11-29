Picker = { active = false }

local cam
local outlined
local ghost
local resolve

local KEYS = {
    lookX = 1, lookY = 2,
    forward = 32, back = 33, left = 34, right = 35, up = 44, down = 38,
    fast = 21, slow = 19,
    confirm = 191, cancel = 194,
    turnL = 241, turnR = 242, flip = 23,
    raise = 172, lower = 173, push = 174, pull = 175,
}

local function text(str, x, y, scale, r, g, b, a)
    SetTextFont(4)
    SetTextScale(scale, scale)
    SetTextColour(r, g, b, a)
    SetTextCentre(true)
    SetTextDropshadow(0, 0, 0, 0, 200)
    SetTextEdge(1, 0, 0, 0, 180)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(str)
    EndTextCommandDisplayText(x, y)
end

local function header(title, sub, colour, hint)
    DrawRect(0.5, 0.058, 0.42, 0.072, 12, 15, 20, 225)
    DrawRect(0.5, 0.0945, 0.42, 0.002, colour[1], colour[2], colour[3], 255)
    text(title, 0.5, 0.031, 0.44, 235, 240, 246, 255)
    text(sub or '', 0.5, 0.062, 0.3, colour[1], colour[2], colour[3], 255)
    if hint then
        DrawRect(0.5, 0.932, 0.62, 0.036, 12, 15, 20, 200)
        text(hint, 0.5, 0.92, 0.3, 214, 222, 232, 235)
    end
end

local function camForward()
    local rot = GetCamRot(cam, 2)
    local pitch, yaw = math.rad(rot.x), math.rad(rot.z)
    local c = math.abs(math.cos(pitch))
    return vector3(-math.sin(yaw) * c, math.cos(yaw) * c, math.sin(pitch))
end

local function aim(range)
    local from = GetCamCoord(cam)
    local to = from + camForward() * range
    local ray = StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, -1, PlayerPedId(), 4)
    local _, hit, at, normal, entity = GetShapeTestResult(ray)
    if DidHit(hit) then return at, normal, entity end
    return nil
end

local function startCam()
    local ped = PlayerPedId()
    local from = GetGameplayCamCoord()
    local rot = GetGameplayCamRot(2)
    cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamCoord(cam, from.x, from.y, from.z)
    SetCamRot(cam, rot.x, 0.0, rot.z, 2)
    SetCamFov(cam, 60.0)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 300, true, true)
    FreezeEntityPosition(ped, true)
end

local function stopCam()
    RenderScriptCams(false, true, 300, true, true)
    if cam then
        SetCamActive(cam, false)
        DestroyCam(cam, true)
        cam = nil
    end
    ClearFocus()
    FreezeEntityPosition(PlayerPedId(), false)
end

local function fly(dt)
    DisableAllControlActions(0)
    EnableControlAction(0, 249, true)

    local rot = GetCamRot(cam, 2)
    local pitch = math.max(-89.0, math.min(89.0, rot.x - GetDisabledControlNormal(0, KEYS.lookY) * 6.0))
    SetCamRot(cam, pitch, 0.0, rot.z - GetDisabledControlNormal(0, KEYS.lookX) * 6.0, 2)

    local speed = 4.0
    if IsDisabledControlPressed(0, KEYS.fast) then speed = 12.0 end
    if IsDisabledControlPressed(0, KEYS.slow) then speed = 1.2 end

    local yaw = math.rad(GetCamRot(cam, 2).z)
    local fwd = camForward()
    local right = vector3(math.cos(yaw), math.sin(yaw), 0.0)
    local move = vector3(0.0, 0.0, 0.0)
    if IsDisabledControlPressed(0, KEYS.forward) then move = move + fwd end
    if IsDisabledControlPressed(0, KEYS.back) then move = move - fwd end
    if IsDisabledControlPressed(0, KEYS.right) then move = move + right end
    if IsDisabledControlPressed(0, KEYS.left) then move = move - right end
    if IsDisabledControlPressed(0, KEYS.up) then move = move + vector3(0.0, 0.0, 1.0) end
    if IsDisabledControlPressed(0, KEYS.down) then move = move - vector3(0.0, 0.0, 1.0) end

    local pos = GetCamCoord(cam)
    local ped = GetEntityCoords(PlayerPedId())
    if #move > 0.0 then
        local nextPos = pos + move * speed * dt
        if #(nextPos - ped) <= 60.0 then
            pos = nextPos
            SetCamCoord(cam, pos.x, pos.y, pos.z)
        end
    end
    SetFocusPosAndVel(pos.x, pos.y, pos.z, 0.0, 0.0, 0.0)
end

local MINT, AMBER, RED, BLUE = { 62, 224, 176 }, { 255, 195, 92 }, { 255, 97, 89 }, { 110, 168, 255 }
local EDGES = { { 1, 2 }, { 2, 4 }, { 4, 3 }, { 3, 1 }, { 5, 6 }, { 6, 8 }, { 8, 7 }, { 7, 5 }, { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 } }

local function setOutline(entity, rgb)
    if outlined and outlined ~= entity and DoesEntityExist(outlined) then
        SetEntityDrawOutline(outlined, false)
    end
    outlined = entity
    if entity and entity ~= 0 then
        rgb = rgb or MINT
        SetEntityDrawOutlineColor(rgb[1], rgb[2], rgb[3], 255)
        SetEntityDrawOutline(entity, true)
    end
end

local function isObject(entity)
    if not entity or entity == 0 or not DoesEntityExist(entity) or GetEntityType(entity) ~= 3 then return false end
    return not Devices.IsDevice(entity)
end

function DoorLikely(entity)
    local model = GetEntityModel(entity)
    local at = GetEntityCoords(entity)
    if DidHit((DoorSystemFindExistingDoor(at.x, at.y, at.z, model))) then return true end
    local name = string.lower(GetEntityArchetypeName(entity) or '')
    for _, hint in ipairs(Config.Scanner.nameHints or {}) do
        if name:find(hint, 1, true) then return true end
    end
    return false
end

local function bestObject(at)
    local door, doorDist = nil, 2.0
    local any, anyDist = nil, 1.2
    for _, obj in ipairs(GetGamePool('CObject')) do
        if isObject(obj) then
            local dist = #(GetEntityCoords(obj) - at)
            if dist < doorDist and DoorLikely(obj) then door, doorDist = obj, dist end
            if dist < anyDist then any, anyDist = obj, dist end
        end
    end
    return door or any
end

local function label(at, str, rgb)
    SetDrawOrigin(at.x, at.y, at.z, 0)
    SetTextScale(0.0, 0.34)
    SetTextFont(4)
    SetTextColour(rgb[1], rgb[2], rgb[3], 255)
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(str)
    EndTextCommandDisplayText(0.0, 0.0)
    ClearDrawOrigin()
end

local function corners(entity)
    local min, max = GetModelDimensions(GetEntityModel(entity))
    if not min or not max then return nil end
    local list = {}
    for _, z in ipairs({ min.z, max.z }) do
        for _, y in ipairs({ min.y, max.y }) do
            for _, x in ipairs({ min.x, max.x }) do
                local p = GetOffsetFromEntityInWorldCoords(entity, x, y, z)
                if not p then return nil end
                list[#list + 1] = p
            end
        end
    end
    return list, max.x - min.x, max.y - min.y
end

local function tri(a, b, c, col)
    DrawPoly(a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z, col[1], col[2], col[3], col[4])
    DrawPoly(c.x, c.y, c.z, b.x, b.y, b.z, a.x, a.y, a.z, col[1], col[2], col[3], col[4])
end

local function face(c, i1, i2, i3, i4, col)
    tri(c[i1], c[i2], c[i3], col)
    tri(c[i1], c[i3], c[i4], col)
end

local function drawDoorBox(entity, rgb, text)
    local c, sx, sy = corners(entity)
    if not c then return end
    for _, e in ipairs(EDGES) do
        local a, b = c[e[1]], c[e[2]]
        DrawLine(a.x, a.y, a.z, b.x, b.y, b.z, rgb[1], rgb[2], rgb[3], 255)
    end
    local fill = { rgb[1], rgb[2], rgb[3], 60 }
    if sy <= sx then
        face(c, 1, 2, 6, 5, fill)
        face(c, 3, 4, 8, 7, fill)
    else
        face(c, 1, 3, 7, 5, fill)
        face(c, 2, 4, 8, 6, fill)
    end
    if text then
        local top = vector3((c[5].x + c[6].x + c[7].x + c[8].x) / 4, (c[5].y + c[6].y + c[7].y + c[8].y) / 4,
            math.max(c[5].z, c[6].z, c[7].z, c[8].z) + 0.3)
        label(top, text, rgb)
    end
end

local function crosshair(rgb)
    DrawRect(0.5, 0.5, 0.0022, 0.0039, rgb[1], rgb[2], rgb[3], 235)
    DrawRect(0.5, 0.5, 0.012, 0.0012, rgb[1], rgb[2], rgb[3], 120)
    DrawRect(0.5, 0.5, 0.0007, 0.021, rgb[1], rgb[2], rgb[3], 120)
end

function ClosedTransform(entity)
    local model = GetEntityModel(entity)
    local at = GetEntityCoords(entity)
    local found = DoorSystemFindExistingDoor(at.x, at.y, at.z, model)

    if not DidHit(found) then
        local probe = joaat('xs_doorlock_probe')
        AddDoorToSystem(probe, model, at.x, at.y, at.z, false, false, false)
        DoorSystemSetDoorState(probe, 4, false, false)
        Wait(60)
        local heading = GetEntityHeading(entity)
        DoorSystemSetDoorState(probe, 0, false, false)
        RemoveDoorFromSystem(probe)
        return at, heading
    end
    return at, GetEntityHeading(entity)
end

function DoorCentroid(model, at, heading)
    local min, max = GetModelDimensions(model)
    local mx, my, mz = (min.x + max.x) / 2, (min.y + max.y) / 2, (min.z + max.z) / 2
    local r = math.rad(heading)
    return vector3(
        at.x + mx * math.cos(r) - my * math.sin(r),
        at.y + mx * math.sin(r) + my * math.cos(r),
        at.z + mz)
end

local function describe(entity)
    local at, heading = ClosedTransform(entity)
    local model = GetEntityModel(entity)
    local name = GetEntityArchetypeName and GetEntityArchetypeName(entity) or ''
    local c = DoorCentroid(model, at, heading)
    return {
        model = model,
        x = at.x, y = at.y, z = at.z, h = heading,
        archetype = name,
        cx = c.x, cy = c.y, cz = c.z,
    }
end

local function finish(value)
    Picker.active = false
    setOutline(nil)
    if ghost and DoesEntityExist(ghost) then DeleteEntity(ghost) end
    ghost = nil
    stopCam()
    local done = resolve
    resolve = nil
    if done then done(value) end
end

function Picker.Abort()
    if Picker.active then finish(nil) end
end

function Picker.PickDoors(count, title)
    if Picker.active then return nil end
    Picker.active = true
    startCam()

    local p = promise.new()
    resolve = function(value) p:resolve(value) end

    CreateThread(function()
        local picked = {}
        local warning, warnUntil = nil, 0

        while Picker.active do
            fly(GetFrameTime())

            local candidate
            local at, _, entity = aim(30.0)
            if at then
                if isObject(entity) then
                    candidate = entity
                else
                    candidate = bestObject(at)
                end
            end

            for i, pick in ipairs(picked) do
                if pick.entity and DoesEntityExist(pick.entity) and pick.entity ~= candidate then
                    drawDoorBox(pick.entity, BLUE, count > 1 and ('Picked %d of %d'):format(i, count) or nil)
                end
            end

            local colour, sub = MINT, count > 1 and ('Door %d of %d'):format(#picked + 1, count) or 'Aim at the door'
            if candidate then
                local existing = ClientDoors.FindByEntity(candidate)
                local already = false
                for _, pick in ipairs(picked) do
                    if pick.entity == candidate then already = true end
                end

                if existing then
                    colour, sub = RED, ('Already door #%d'):format(existing)
                elseif already then
                    colour, sub = BLUE, 'You picked this one already'
                elseif DoorLikely(candidate) then
                    colour, sub = MINT, 'On a door. Press Enter to pick it'
                else
                    colour, sub = AMBER, 'Might not be a door. Enter picks it anyway'
                end

                local name = GetEntityArchetypeName(candidate)
                drawDoorBox(candidate, colour, (name and name ~= '') and name or nil)
                setOutline(candidate, colour)
            else
                setOutline(nil)
                colour = { 200, 208, 220 }
            end
            crosshair(colour)

            if warning and GetGameTimer() < warnUntil then colour, sub = RED, warning end
            header(title or 'Pick the door', sub, colour,
                'WASD fly   Shift fast   Alt slow   Q/E up and down   Enter pick   Backspace cancel')

            if IsDisabledControlJustPressed(0, KEYS.confirm) and candidate then
                local existing = ClientDoors.FindByEntity(candidate)
                local same = false
                for _, pick in ipairs(picked) do
                    if pick.entity == candidate then same = true end
                end

                if existing then
                    warning, warnUntil = ('That is already door #%d'):format(existing), GetGameTimer() + 2500
                elseif same then
                    warning, warnUntil = 'You already picked that one', GetGameTimer() + 2500
                else
                    local info = describe(candidate)
                    info.entity = candidate
                    picked[#picked + 1] = info
                    if #picked >= count then
                        for _, pick in ipairs(picked) do pick.entity = nil end
                        finish(picked)
                        break
                    end
                end
            end

            if IsDisabledControlJustPressed(0, KEYS.cancel) then
                finish(nil)
                break
            end

            Wait(0)
        end
    end)

    return Citizen.Await(p)
end

local DEVICE_REACH = 8.0

local function deviceDistance(pos, near, entities)
    local best
    for _, e in ipairs(entities or {}) do
        local model = tonumber(e.model)
        if model and e.x and e.y and e.z then
            local min, max = GetModelDimensions(model)
            if min and max then
                local r = math.rad(tonumber(e.h) or 0.0)
                local dx, dy, dz = pos.x - e.x, pos.y - e.y, pos.z - e.z
                local lx = dx * math.cos(r) + dy * math.sin(r)
                local ly = -dx * math.sin(r) + dy * math.cos(r)
                local ox = math.max(min.x - lx, 0.0, lx - max.x)
                local oy = math.max(min.y - ly, 0.0, ly - max.y)
                local oz = math.max(min.z - dz, 0.0, dz - max.z)
                local d = math.sqrt(ox * ox + oy * oy + oz * oz)
                if not best or d < best then best = d end
            end
        end
    end
    if best then return best end
    return #(vector3(pos.x, pos.y, pos.z) - vector3(near.x, near.y, near.z))
end

function Picker.PlaceDevice(model, near, entities)
    if Picker.active then return nil end

    local hash = joaat(model)
    if not IsModelInCdimage(hash) then return { error = ('%s is not in the game files.'):format(model) } end
    RequestModel(hash)
    local waited = 0
    while not HasModelLoaded(hash) and waited < 4000 do
        Wait(25)
        waited = waited + 25
    end
    if not HasModelLoaded(hash) then return { error = ('%s did not load.'):format(model) } end

    Picker.active = true
    startCam()

    ghost = CreateObjectNoOffset(hash, near.x, near.y, near.z, false, false, false)
    SetEntityAlpha(ghost, 200, false)
    SetEntityCollision(ghost, false, false)
    FreezeEntityPosition(ghost, true)
    SetModelAsNoLongerNeeded(hash)

    local flat = Devices.IsFlat(hash)
    local p = promise.new()
    resolve = function(value) p:resolve(value) end

    CreateThread(function()
        local turn, depth, lift = 0.0, 0.0, 0.0
        local last

        while Picker.active do
            fly(GetFrameTime())

            local at, normal = aim(12.0)
            if at then
                local n = normal or vector3(0.0, 0.0, 1.0)
                local heading = math.deg(math.atan(-n.x, n.y))
                if math.abs(n.z) > 0.7 then heading = GetCamRot(cam, 2).z + 180.0 end

                if IsDisabledControlPressed(0, KEYS.turnL) then turn = turn + 3.0 end
                if IsDisabledControlPressed(0, KEYS.turnR) then turn = turn - 3.0 end
                if IsDisabledControlJustPressed(0, KEYS.flip) then turn = turn + 180.0 end
                if IsDisabledControlPressed(0, KEYS.raise) then lift = lift + 0.004 end
                if IsDisabledControlPressed(0, KEYS.lower) then lift = lift - 0.004 end
                if IsDisabledControlPressed(0, KEYS.push) then depth = depth - 0.002 end
                if IsDisabledControlPressed(0, KEYS.pull) then depth = depth + 0.002 end

                local pos = at + n * (0.01 + depth) + vector3(0.0, 0.0, lift)
                local h, spin = (heading + turn) % 360, nil
                if flat then h, spin = heading % 360, turn % 360 end

                local origin, rot = Devices.Pose(hash, pos.x, pos.y, pos.z, h, spin)
                SetEntityCoordsNoOffset(ghost, origin.x, origin.y, origin.z, false, false, false)
                if rot then
                    SetEntityRotation(ghost, rot.x, rot.y, rot.z, 2, true)
                else
                    SetEntityHeading(ghost, h)
                end
                last = { x = pos.x, y = pos.y, z = pos.z, h = h, spin = (spin and spin ~= 0) and spin or nil }
            end

            local gap = last and deviceDistance(last, near, entities)
            local far = gap and gap > DEVICE_REACH
            header('Place the ' .. model, far and ('Too far from the door (%.1f m, %.0f m at most)'):format(gap, DEVICE_REACH) or 'Aim at the wall next to the door', far and { 255, 97, 89 } or { 62, 224, 176 },
                'Scroll turn   F flip   Arrows up, down, in, out   Enter place   Backspace cancel')

            if IsDisabledControlJustPressed(0, KEYS.confirm) and last and not far then
                if GetInteriorFromEntity(ghost) ~= 0 then last.room = GetRoomKeyFromEntity(ghost) end
                finish(last)
                break
            end
            if IsDisabledControlJustPressed(0, KEYS.cancel) then
                finish(nil)
                break
            end

            Wait(0)
        end
    end)

    return Citizen.Await(p)
end
