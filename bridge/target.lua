Target = { name = 'none', zones = {} }

if IsDuplicityVersion() or not Config then return end

do
    local wanted = Config.Bridges and Config.Bridges.target or 'none'

    if wanted == 'auto' then
        if GetResourceState('ox_target') == 'started' then
            wanted = 'ox_target'
        elseif GetResourceState('qb-target') == 'started' then
            wanted = 'qb-target'
        else
            wanted = 'none'
        end
    end

    if wanted ~= 'none' and GetResourceState(wanted) ~= 'started' then
        print(('^3[XS-DoorLock]^0 Config.Bridges.target is %s but it is not running. Doors use the lock icon instead.'):format(wanted))
        wanted = 'none'
    end

    Target.name = wanted
end

function Target.Enabled()
    return Target.name ~= 'none'
end

function Target.Remove(key)
    local zone = Target.zones[key]
    if not zone then return end

    if Target.name == 'ox_target' then
        exports.ox_target:removeZone(zone)
    elseif Target.name == 'qb-target' then
        exports['qb-target']:RemoveZone(zone)
    end
    Target.zones[key] = nil
end

function Target.AddPoint(key, coords, radius, options)
    Target.Remove(key)

    if Target.name == 'ox_target' then
        local list = {}
        for i, o in ipairs(options) do
            list[i] = {
                name = ('xs_doorlock_%s_%d'):format(key, i),
                icon = o.icon,
                label = o.label,
                distance = o.distance,
                canInteract = o.canInteract and function() return o.canInteract() end or nil,
                onSelect = function() CreateThread(o.onSelect) end,
            }
        end
        Target.zones[key] = exports.ox_target:addSphereZone({ coords = coords, radius = radius, debug = Config.Debug, options = list })
    elseif Target.name == 'qb-target' then
        local name = 'xs_doorlock_' .. key
        local list, reach = {}, 2.0
        for i, o in ipairs(options) do
            reach = math.max(reach, o.distance or 2.0)
            list[i] = {
                icon = o.icon,
                label = o.label,
                canInteract = o.canInteract and function() return o.canInteract() end or nil,
                action = function() CreateThread(o.onSelect) end,
            }
        end
        exports['qb-target']:AddCircleZone(name, coords, radius, { name = name, debugPoly = Config.Debug, useZ = true }, { options = list, distance = reach })
        Target.zones[key] = name
    end
end

function Target.Clear()
    for key in pairs(Target.zones) do Target.Remove(key) end
end
