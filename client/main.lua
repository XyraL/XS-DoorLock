Ui = { focus = false }

function Ui.Send(action, data)
    data = data or {}
    data.action = action
    SendNUIMessage(data)
end

function Ui.Focus(on)
    Ui.focus = on == true
    SetNuiFocus(Ui.focus, Ui.focus)
end

function DidHit(value)
    return value == true or value == 1
end

local function fetchDoors()
    local list = lib.callback.await('XS-DoorLock:server:doors', false)
    if type(list) == 'table' then ClientDoors.Reset(list) end
end

local function sendInit()
    Ui.Send('init', {
        text = TextTable('ui_'),
        sounds = { enabled = Config.Sounds.enabled, volume = Config.Sounds.volume },
    })
end

CreateThread(function()
    while not NetworkIsSessionStarted() do Wait(250) end
    sendInit()
    Interact.Setup()
    fetchDoors()
    Wait(5000)
    sendInit()
end)

RegisterNetEvent('XS-DoorLock:client:doors', function(list)
    if type(list) == 'table' then ClientDoors.Reset(list) end
end)

RegisterNetEvent('XS-DoorLock:client:door', function(id, door)
    if door then
        ClientDoors.Put(door)
    else
        ClientDoors.Remove(id)
    end
end)

RegisterNetEvent('XS-DoorLock:client:state', function(id, locked, src, via)
    ClientDoors.SetState(id, locked, src, via)
end)

RegisterNetEvent('XS-DoorLock:client:diag', function()
    local loaded = 0
    for _ in pairs(ClientDoors.list) do loaded = loaded + 1 end
    TriggerEvent('chat:addMessage', { args = { 'XS-DoorLock', ('your game: target=%s keys=%s doors loaded=%d near you=%d'):format(
        Target.Detect(), Interact.UsesKeys() and 'on' or 'off', loaded, #ClientDoors.near) } })
end)

RegisterNetEvent('XS-DoorLock:client:alarm', function(id, seconds)
    local door = ClientDoors.list[id]
    if door then Sounds.Alarm(door, seconds) end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if Ui.focus then SetNuiFocus(false, false) end
    Picker.Abort()
    Scanner.Clear()
    Devices.Clear()
    ClientDoors.Cleanup()
    Target.Clear()
end)
