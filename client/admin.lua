Admin = { open = false }

local function call(name, ...)
    return lib.callback.await('XS-DoorLock:admin:' .. name, false, ...)
end

local function here()
    local c = GetEntityCoords(PlayerPedId())
    return { x = c.x, y = c.y, z = c.z }
end

local function openConsole()
    if Admin.open or Picker.active then return end
    local data = call('open')
    if not data then
        Framework.Notify(Text('no_console'), 'error')
        return
    end

    Admin.open = true
    data.me = data.me or {}
    data.me.at = here()
    Ui.Focus(true)
    Ui.Send('console', { data = data })
end

RegisterCommand(Config.Admin.command or 'doors', openConsole, false)

local function hideForWorld()
    Ui.Focus(false)
    Ui.Send('console:hide')
end

local function backToConsole()
    Ui.Send('console:show', { at = here() })
    Ui.Focus(true)
end

local function teleport(p, heading)
    local ped = PlayerPedId()
    DoScreenFadeOut(200)
    local waited = 0
    while not IsScreenFadedOut() and waited < 1000 do
        Wait(10)
        waited = waited + 10
    end

    RequestCollisionAtCoord(p.x, p.y, p.z)
    SetEntityCoordsNoOffset(ped, p.x, p.y, p.z, false, false, false)
    waited = 0
    while not HasCollisionLoadedAroundEntity(ped) and waited < 2000 do
        Wait(50)
        waited = waited + 50
    end

    local found, ground = GetGroundZFor_3dCoord(p.x, p.y, p.z + 1.0, false)
    if DidHit(found) and math.abs(ground - p.z) < 3.0 then
        SetEntityCoordsNoOffset(ped, p.x, p.y, ground, false, false, false)
    end
    if heading then SetEntityHeading(ped, heading) end
    DoScreenFadeIn(250)
end

RegisterNUICallback('console:close', function(_, cb)
    Admin.open = false
    Scanner.Clear()
    Ui.Focus(false)
    cb(true)
end)

RegisterNUICallback('console:refresh', function(_, cb) cb(call('refresh')) end)
RegisterNUICallback('console:save', function(door, cb) cb(call('saveDoor', door)) end)
RegisterNUICallback('console:delete', function(data, cb) cb(call('deleteDoor', data.id)) end)
RegisterNUICallback('console:state', function(data, cb) cb(call('setState', data.id, data.locked == true)) end)
RegisterNUICallback('console:building', function(data, cb) cb(call('building', data.action, data)) end)
RegisterNUICallback('console:players', function(_, cb) cb(call('players')) end)
RegisterNUICallback('console:search', function(data, cb) cb(call('search', data.query)) end)
RegisterNUICallback('console:give', function(data, cb) cb(call('give', data.kind, data.id, data.target)) end)
RegisterNUICallback('console:changeLock', function(data, cb) cb(call('changeLock', data.id)) end)
RegisterNUICallback('console:copy', function(data, cb) cb(call('copy', data.from, data.to, data.parts)) end)

RegisterNUICallback('console:bulk', function(data, cb)
    local result = call('bulk', data)
    Scanner.Clear()
    cb(result)
end)

RegisterNUICallback('console:where', function(_, cb) cb(here()) end)

RegisterNUICallback('console:teleport', function(data, cb)
    local p = data and data.point
    if type(p) == 'table' and tonumber(p.x) and tonumber(p.y) and tonumber(p.z) then
        cb(true)
        teleport(vector3(p.x + 0.0, p.y + 0.0, p.z + 0.0), tonumber(data.heading))
        return
    end
    cb(false)
end)

RegisterNUICallback('console:pickDoor', function(data, cb)
    hideForWorld()
    local picked = Picker.PickDoors(math.max(1, math.min(2, tonumber(data.count) or 1)), data.title)
    backToConsole()

    if not picked then
        cb({ ok = false })
        return
    end

    local entities, cx, cy, cz = {}, 0.0, 0.0, 0.0
    for i, p in ipairs(picked) do
        entities[i] = { model = p.model, x = p.x, y = p.y, z = p.z, h = p.h }
        cx, cy, cz = cx + p.cx, cy + p.cy, cz + p.cz
    end
    local n = #picked

    cb({
        ok = true,
        entities = entities,
        center = { x = cx / n, y = cy / n, z = cz / n },
        archetype = picked[1].archetype,
        guess = n == 2 and 'double' or GuessDoorType(picked[1].archetype),
    })
end)

RegisterNUICallback('console:placeDevice', function(data, cb)
    if type(data.model) ~= 'string' or type(data.near) ~= 'table' then
        cb({ ok = false, error = 'Pick the door first.' })
        return
    end

    hideForWorld()
    local result = Picker.PlaceDevice(data.model, vector3(data.near.x + 0.0, data.near.y + 0.0, data.near.z + 0.0), type(data.entities) == 'table' and data.entities or nil)
    backToConsole()

    if not result then
        cb({ ok = false })
    elseif result.error then
        cb({ ok = false, error = result.error })
    else
        cb({ ok = true, device = { model = data.model, x = result.x, y = result.y, z = result.z, h = result.h, spin = result.spin, room = result.room } })
    end
end)

RegisterNUICallback('console:scan', function(_, cb)
    cb({ ok = true, results = Scanner.Run(), at = here() })
end)

RegisterNUICallback('console:scanCheck', function(data, cb)
    Scanner.SetChecked(data.index, data.checked)
    cb(true)
end)

RegisterNUICallback('console:scanFocus', function(data, cb)
    Scanner.Focus(data.index)
    cb(true)
end)

RegisterNUICallback('console:scanClear', function(_, cb)
    Scanner.Clear()
    cb(true)
end)

RegisterNUICallback('console:look', function(_, cb)
    cb(true)
    hideForWorld()
    CreateThread(function()
        while true do
            BeginTextCommandDisplayHelp('STRING')
            AddTextComponentSubstringPlayerName('~INPUT_FRONTEND_RRIGHT~ Back to the console')
            EndTextCommandDisplayHelp(0, false, false, -1)
            if IsControlJustPressed(0, 194) or IsDisabledControlJustPressed(0, 194) then break end
            Wait(0)
        end
        backToConsole()
    end)
end)
