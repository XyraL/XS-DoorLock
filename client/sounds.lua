Sounds = {}

local OPEN = { key = 'bolt', keycard = 'maglock', keypad = 'maglock', padlock = 'shackle', fingerprint = 'maglock', eye = 'maglock', button = 'maglock' }
local CLOSE = { key = 'bolt', keycard = 'click', keypad = 'click', padlock = 'shackle', fingerprint = 'click', eye = 'click', button = 'click' }

local function vec(p)
    return vector3(p.x, p.y, p.z)
end

function Sounds.At(point, name, scale)
    if not Config.Sounds.enabled or not point or name == 'none' then return end

    local cam = GetFinalRenderedCamCoord()
    local at = vec(point)
    local dist = #(cam - at)
    local range = Config.Sounds.range or 14.0
    if dist > range then return end

    local volume = (Config.Sounds.volume or 0.5) * ((1.0 - dist / range) ^ 1.6) * (scale or 1.0)
    local rot = GetFinalRenderedCamRot(2)
    local yaw = math.rad(rot.z)
    local dir = at - cam
    local pan = 0.0
    if dist > 0.5 then
        pan = (dir.x * math.cos(yaw) + dir.y * math.sin(yaw)) / dist
    end

    Ui.Send('sound', { name = name, volume = volume, pan = math.max(-1.0, math.min(1.0, pan)) })
end

function Sounds.ForState(door, locked)
    local point = door.device or door.center
    local name = door.sound
    if not name or name == 'auto' then
        name = locked and CLOSE[door.lock] or OPEN[door.lock]
    end
    Sounds.At(point, name)

    local t = DoorTypes[door.type]
    if t and (t.auto or t.turn) then Sounds.At(door.center, 'motor', 0.8) end
end

function Sounds.Alarm(door, seconds)
    local point = door.device or door.center
    local untilTime = GetGameTimer() + (seconds or 10) * 1000
    CreateThread(function()
        while GetGameTimer() < untilTime do
            Sounds.At(point, 'alarm', 1.4)
            Wait(1000)
        end
    end)
end

function Sounds.Local(name, volume)
    if not Config.Sounds.enabled then return end
    Ui.Send('sound', { name = name, volume = (Config.Sounds.volume or 0.5) * (volume or 1.0), pan = 0.0 })
end
