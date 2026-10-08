Target = { name = nil, zones = {} }

if IsDuplicityVersion() or not Config then return end

local SUPPORTED = { 'ox_target', 'qb-target', 'sleepless_interact', 'interact', 'qtarget' }

local function supported(name)
    for _, s in ipairs(SUPPORTED) do
        if s == name then return true end
    end
    return false
end

local function running(name)
    local state = GetResourceState(name)
    return state == 'started' or state == 'starting'
end

function Target.Detect()
    if Target.name then return Target.name end

    local wanted = Config.Bridges and Config.Bridges.target or 'auto'

    if wanted == 'auto' then
        wanted = 'none'
        for _, name in ipairs(SUPPORTED) do
            if running(name) then
                wanted = name
                break
            end
        end
    elseif wanted ~= 'none' then
        if not supported(wanted) then
            print(('^3[XS-DoorLock]^0 Config.Bridges.target is %s, which XS-DoorLock does not know. Use %s, or none.'):format(wanted, table.concat(SUPPORTED, ', ')))
            wanted = 'none'
        elseif not running(wanted) then
            print(('^3[XS-DoorLock]^0 Config.Bridges.target is %s but it is not running. Doors use the keys instead.'):format(wanted))
            wanted = 'none'
        end
    end

    Target.name = wanted
    if Config.Debug then print(('^2[XS-DoorLock]^0 target: %s'):format(wanted)) end
    return wanted
end

function Target.Enabled()
    return Target.Detect() ~= 'none'
end

local function guarded(fn)
    return function() CreateThread(fn) end
end

local function check(fn)
    if not fn then return nil end
    return function() return fn() == true end
end

local function oxStyle(key, options)
    local list = {}
    for i, o in ipairs(options) do
        list[i] = {
            name = ('xs_doorlock_%s_%d'):format(key, i),
            icon = o.icon,
            label = o.label,
            distance = o.distance,
            canInteract = check(o.canInteract),
            onSelect = guarded(o.onSelect),
        }
    end
    return list
end

function Target.Remove(key)
    local zone = Target.zones[key]
    if not zone then return end
    Target.zones[key] = nil

    if Target.name == 'ox_target' then
        exports.ox_target:removeZone(zone)
    elseif Target.name == 'sleepless_interact' then
        exports.sleepless_interact:removeCoords(zone)
    elseif Target.name == 'interact' then
        exports.interact:RemoveInteraction(zone)
    elseif Target.name == 'qb-target' or Target.name == 'qtarget' then
        exports[Target.name]:RemoveZone(zone)
    end
end

function Target.AddPoint(key, coords, radius, options)
    if not Target.Enabled() then return end
    Target.Remove(key)

    local reach = 1.0
    for _, o in ipairs(options) do reach = math.max(reach, o.distance or 2.0) end
    local name = 'xs_doorlock_' .. key

    if Target.name == 'ox_target' then
        Target.zones[key] = exports.ox_target:addSphereZone({
            coords = coords, radius = radius, debug = Config.Debug, options = oxStyle(key, options),
        })
    elseif Target.name == 'sleepless_interact' then
        Target.zones[key] = exports.sleepless_interact:addCoords(coords, oxStyle(key, options))
    elseif Target.name == 'interact' then
        local list = {}
        for i, o in ipairs(options) do
            list[i] = { label = o.label, canInteract = check(o.canInteract), action = guarded(o.onSelect) }
        end
        exports.interact:AddInteraction({
            coords = coords, distance = Config.Interact.showDistance or 5.0, interactDst = reach,
            id = name, name = name, options = list,
        })
        Target.zones[key] = name
    elseif Target.name == 'qb-target' or Target.name == 'qtarget' then
        local list = {}
        for i, o in ipairs(options) do
            list[i] = { icon = o.icon, label = o.label, canInteract = check(o.canInteract), action = guarded(o.onSelect) }
        end
        exports[Target.name]:AddCircleZone(name, coords, radius, { name = name, debugPoly = Config.Debug, useZ = true }, { options = list, distance = reach })
        Target.zones[key] = name
    end
end

function Target.Clear()
    for key in pairs(Target.zones) do Target.Remove(key) end
end
