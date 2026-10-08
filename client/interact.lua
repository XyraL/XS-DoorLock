Interact = { busy = false, current = nil, codeDoor = nil }

local SPRITES = 'mpsafecracking'
local MIN_TIME = { key = 450, keycard = 700, keypad = 200, padlock = 200, fingerprint = 1100, eye = 1300, button = 250 }
local pickCache = {}

local function promptKey(command)
    return ('~INPUT_%X~'):format((joaat(command) | 0x80000000) & 0xFFFFFFFF)
end

local function reasonText(result)
    local reason = result and result.reason or 'denied_list'
    if reason == 'lockout' then
        local left = tonumber(result.left) or 0
        return Text('lockout', { time = ('%d:%02d'):format(left // 60, left % 60) })
    end
    if reason == 'wrong_code' then
        if (result.left or 0) <= 1 then return Text('wrong_code_last') end
        return Text('wrong_code', { left = result.left })
    end
    if reason == 'pick_broke' then
        return Text('pick_broke', { item = result.item or 'lockpick' })
    end
    if reason == 'busy' then return '' end
    return Text(reason)
end

local function playAnim()
    if not Config.Interact.animation then return end
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then return end
    lib.requestAnimDict('anim@heists@keycard@')
    TaskPlayAnim(ped, 'anim@heists@keycard@', 'exit', 8.0, 1.0, -1, 48, 0, false, false, false)
    RemoveAnimDict('anim@heists@keycard@')
end

local function canPick(door)
    if not door.pickable or not door.state then return false end
    local now = GetGameTimer()
    local cached = pickCache[door.id]
    if cached and now - cached.at < 4000 then return cached.value end

    pickCache[door.id] = { value = cached and cached.value or false, at = now }
    CreateThread(function()
        local ok = lib.callback.await('XS-DoorLock:server:canPick', false, door.id)
        pickCache[door.id] = { value = ok == true, at = GetGameTimer() }
    end)
    return pickCache[door.id].value
end

function Interact.Use(door)
    if Interact.busy or not door or Ui.focus then return end
    Interact.busy = true

    playAnim()
    Ui.Send('popup', { lock = door.lock, phase = 'working', name = door.name, locked = door.state })

    local started = GetGameTimer()
    local result = lib.callback.await('XS-DoorLock:server:use', false, door.id) or { ok = false, reason = 'door_missing' }
    local spent = GetGameTimer() - started
    local wait = (MIN_TIME[door.lock] or 250) - spent
    if wait > 0 then Wait(wait) end

    if result.ok then
        Ui.Send('popup', { lock = door.lock, phase = 'granted', locked = result.locked })
    elseif result.needs == 'code' then
        Ui.Send('popup', { phase = 'hide' })
        Interact.OpenCode(door, result)
    elseif result.reason ~= 'busy' then
        Ui.Send('popup', { lock = door.lock, phase = 'denied', reason = reasonText(result) })
    else
        Ui.Send('popup', { phase = 'hide' })
    end

    Interact.busy = false
end

function Interact.OpenCode(door, info)
    Interact.codeDoor = door.id
    Ui.Focus(true)
    Ui.Send('code', {
        lock = door.lock,
        id = door.id,
        name = door.name,
        digits = info.digits,
        locked = info.locked,
        min = Config.Codes.keypadMin,
        max = Config.Codes.keypadMax,
    })
end

RegisterNUICallback('lock:code', function(data, cb)
    local id = tonumber(data and data.id)
    if not id or id ~= Interact.codeDoor then
        cb({ ok = false, reason = 'door_missing', text = Text('door_missing') })
        return
    end

    local result = lib.callback.await('XS-DoorLock:server:code', false, id, tostring(data.code or '')) or { ok = false, reason = 'door_missing' }
    result.text = result.ok and '' or reasonText(result)
    cb(result)
end)

RegisterNUICallback('lock:close', function(_, cb)
    Interact.codeDoor = nil
    Ui.Focus(false)
    cb(true)
end)

function Interact.Pick(door)
    if Interact.busy or not door or Ui.focus then return end
    Interact.busy = true

    local start = lib.callback.await('XS-DoorLock:server:pickStart', false, door.id)
    if not start or not start.ok then
        Framework.Notify(reasonText(start or { reason = 'no_lockpick' }), 'error')
        Interact.busy = false
        return
    end

    local ped = PlayerPedId()
    lib.requestAnimDict('mp_common_heist')
    TaskPlayAnim(ped, 'mp_common_heist', 'pick_door', 3.0, 3.0, -1, 49, 0, false, false, false)

    local success = lib.skillCheck(start.difficulty)

    StopAnimTask(ped, 'mp_common_heist', 'pick_door', 1.0)
    RemoveAnimDict('mp_common_heist')

    local result = lib.callback.await('XS-DoorLock:server:pickEnd', false, door.id, start.token, success == true) or {}
    if result.ok then
        Framework.Notify(Text('picked'), 'success')
    else
        Framework.Notify(reasonText(result), 'error')
    end

    pickCache[door.id] = nil
    Interact.busy = false
end

local function nearestInReach(filter)
    local here = GetEntityCoords(PlayerPedId())
    local best, bestDist
    for _, door in ipairs(ClientDoors.near) do
        local dist = #(here - ClientDoors.Point(door))
        if dist <= (door.reach or 2.0) and (not filter or filter(door)) and (not bestDist or dist < bestDist) then
            best, bestDist = door, dist
        end
    end
    return best
end

function Interact.UseNearest()
    local door = nearestInReach()
    if door then Interact.Use(door) end
end

function Interact.PickNearest()
    local door = nearestInReach(function(d) return d.pickable and d.state end)
    if door then Interact.Pick(door) end
end

local ICONS = {
    key = 'fas fa-key', keycard = 'fas fa-id-card', keypad = 'fas fa-keyboard', padlock = 'fas fa-lock',
    fingerprint = 'fas fa-fingerprint', eye = 'fas fa-eye', button = 'fas fa-hand-pointer',
}

local function zoneRadius(door)
    if door.device then return 0.45 end
    local widest = 0.0
    for _, e in ipairs(door.entities or {}) do
        local min, max = GetModelDimensions(e.model)
        if min and max then widest = math.max(widest, max.x - min.x, max.y - min.y) end
    end
    local leaves = math.max(1, #(door.entities or {}))
    if widest <= 0.0 then return leaves > 1 and 1.2 or 0.8 end
    return math.max(0.6, math.min(2.2, widest * leaves * 0.45))
end

local function addTarget(door)
    Target.AddPoint(door.id, ClientDoors.Point(door), zoneRadius(door), {
        {
            icon = ICONS[door.lock] or 'fas fa-lock',
            label = LockVerb(door.lock, door.state),
            distance = door.reach or 2.0,
            onSelect = function() Interact.Use(ClientDoors.list[door.id]) end,
        },
        {
            icon = 'fas fa-screwdriver',
            label = Text('verb_pick'),
            distance = door.reach or 2.0,
            canInteract = function()
                local current = ClientDoors.list[door.id]
                return current ~= nil and canPick(current)
            end,
            onSelect = function() Interact.Pick(ClientDoors.list[door.id]) end,
        },
    })
end

function Interact.Refresh()
    if not Target.Enabled() then return end
    Target.Clear()
    for _, door in pairs(ClientDoors.list) do addTarget(door) end
end

function Interact.StateChanged(door)
    pickCache[door.id] = nil
    if Target.Enabled() then addTarget(door) end
end

local function drawIcon(at, locked, strong)
    SetDrawOrigin(at.x, at.y, at.z, 0)
    local w = strong and 0.02 or 0.015
    local r, g, b = 255, 255, 255
    if strong then
        if locked then r, g, b = 255, 120, 112 else r, g, b = 110, 235, 180 end
    end
    DrawSprite(SPRITES, locked and 'lock_closed' or 'lock_open', 0.0, 0.0, w, w * GetAspectRatio(false), 0.0, r, g, b, strong and 230 or 150)
    ClearDrawOrigin()
end

local function helpText(door, pickable)
    local line = promptKey('+xs_doorlock_use') .. ' ' .. LockVerb(door.lock, door.state) .. ' · ' .. door.name
    if pickable then
        line = line .. '~n~' .. promptKey('+xs_doorlock_pick') .. ' ' .. Text('verb_pick')
    end
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(line)
    EndTextCommandDisplayHelp(0, false, false, -1)
end

local function promptLoop(useKeys)
    RequestStreamedTextureDict(SPRITES, false)

    while true do
        local sleep = 400

        if not Ui.focus and not Picker.active and #ClientDoors.near > 0 then
            local here = GetEntityCoords(PlayerPedId())
            local show = Config.Interact.showDistance or 5.0
            local best, bestDist

            for _, door in ipairs(ClientDoors.near) do
                local dist = #(here - ClientDoors.Point(door))
                if dist <= show and (not bestDist or dist < bestDist) then best, bestDist = door, dist end
            end

            Interact.current = nil
            if best then
                sleep = 0
                local inReach = bestDist <= (best.reach or 2.0)
                if inReach then Interact.current = best end

                if not best.hidden then
                    if Config.Interact.icon ~= false then
                        drawIcon(ClientDoors.Point(best), best.state, inReach)
                    end
                    if useKeys and inReach and not Interact.busy then
                        helpText(best, canPick(best))
                    end
                end
            end
        end

        Wait(sleep)
    end
end

function Interact.UsesKeys()
    local keys = Config.Interact.keys
    if keys == true then return true end
    if keys == false then return false end
    return not Target.Enabled()
end

function Interact.Setup()
    if Interact.ready then return end
    Interact.ready = true

    local useKeys = Interact.UsesKeys()
    if useKeys then
        RegisterCommand('+xs_doorlock_use', function() Interact.UseNearest() end, false)
        RegisterCommand('-xs_doorlock_use', function() end, false)
        RegisterKeyMapping('+xs_doorlock_use', Text('keybind_use'), 'keyboard', Config.Interact.key or 'E')

        RegisterCommand('+xs_doorlock_pick', function() Interact.PickNearest() end, false)
        RegisterCommand('-xs_doorlock_pick', function() end, false)
        RegisterKeyMapping('+xs_doorlock_pick', Text('keybind_pick'), 'keyboard', Config.Interact.pickKey or 'G')
    end

    if useKeys or Config.Interact.icon ~= false then
        CreateThread(function() promptLoop(useKeys) end)
    end

    Interact.Refresh()
end

RegisterNetEvent('lockpicks:UseLockpick', function()
    Interact.PickNearest()
end)

exports('UseClosestDoor', function() Interact.UseNearest() end)
exports('PickClosestDoor', function() Interact.PickNearest() end)
exports('GetClosestDoor', function()
    local door = nearestInReach()
    return door and { id = door.id, name = door.name, lock = door.lock, locked = door.state } or nil
end)
