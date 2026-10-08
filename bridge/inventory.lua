Inv = { name = nil }

if not Config then return end

local DETECT_ORDER = {
    'ox_inventory', 'qb-inventory', 'qs-inventory', 'ps-inventory',
    'lj-inventory', 'codem-inventory', 'core_inventory',
}

do
    local forced = Config.Bridges and Config.Bridges.inventory or 'auto'
    if forced ~= 'auto' then
        Inv.name = forced
    else
        for _, r in ipairs(DETECT_ORDER) do
            if GetResourceState(r) == 'started' then Inv.name = r break end
        end
    end

    if not Inv.name then
        print('^1[XS-DoorLock]^0 No supported inventory found. Keys, cards and lockpicks will not work. Start one of: ' .. table.concat(DETECT_ORDER, ', '))
    end
end

function Inv.Count(src, item)
    if not item or item == '' then return 0 end

    if Inv.name == 'ox_inventory' then
        return exports.ox_inventory:Search(src, 'count', item) or 0
    end

    if Inv.name == 'qs-inventory' then
        local ok, total = pcall(function() return exports['qs-inventory']:GetItemTotalAmount(src, item) end)
        if ok then return total or 0 end
    end

    local player = Framework.GetPlayer(src)
    if not player then return 0 end

    local count = 0
    for _, it in pairs(player.PlayerData.items or {}) do
        if it and it.name == item then count = count + (it.amount or it.count or 1) end
    end
    return count
end

function Inv.Has(src, item, count)
    return Inv.Count(src, item) >= (count or 1)
end

function Inv.Slots(src, item)
    local out = {}

    if Inv.name == 'ox_inventory' then
        for _, slot in ipairs(exports.ox_inventory:Search(src, 'slots', item) or {}) do
            out[#out + 1] = { slot = slot.slot, metadata = slot.metadata or {} }
        end
        return out
    end

    local items
    if Inv.name == 'qs-inventory' then
        local ok, inventory = pcall(function() return exports['qs-inventory']:GetInventory(src) end)
        if ok then items = inventory end
    end

    if not items then
        local player = Framework.GetPlayer(src)
        items = player and player.PlayerData.items or {}
    end

    for _, it in pairs(items) do
        if it and it.name == item then
            out[#out + 1] = { slot = it.slot, metadata = it.info or it.metadata or {} }
        end
    end
    return out
end

function Inv.Add(src, item, count, metadata)
    if not item or item == '' then return false end
    count = count or 1

    if Inv.name == 'ox_inventory' then
        if not exports.ox_inventory:CanCarryItem(src, item, count, metadata) then return false end
        return exports.ox_inventory:AddItem(src, item, count, metadata) and true or false
    end

    if Inv.name == 'qs-inventory' then
        local ok, added = pcall(function() return exports['qs-inventory']:AddItem(src, item, count, nil, metadata) end)
        if ok then return added and true or false end
    end

    local player = Framework.GetPlayer(src)
    if not player then return false end
    local added = player.Functions.AddItem(item, count, nil, metadata) and true or false

    if added and Framework.core and Framework.core.Shared.Items and Framework.core.Shared.Items[item] then
        TriggerClientEvent('qb-inventory:client:ItemBox', src, Framework.core.Shared.Items[item], 'add', count)
    end
    return added
end

function Inv.Remove(src, item, count, slot)
    if not item or item == '' then return true end
    count = count or 1

    if Inv.name == 'ox_inventory' then
        return exports.ox_inventory:RemoveItem(src, item, count, nil, slot) and true or false
    end

    if Inv.name == 'qs-inventory' then
        local ok, removed = pcall(function() return exports['qs-inventory']:RemoveItem(src, item, count, slot) end)
        if ok then return removed and true or false end
    end

    local player = Framework.GetPlayer(src)
    if not player then return false end
    local removed = player.Functions.RemoveItem(item, count, slot) and true or false

    if removed and Framework.core and Framework.core.Shared.Items and Framework.core.Shared.Items[item] then
        TriggerClientEvent('qb-inventory:client:ItemBox', src, Framework.core.Shared.Items[item], 'remove', count)
    end
    return removed
end

function Inv.Exists(item)
    if not item or item == '' then return true end

    if Inv.name == 'ox_inventory' then
        return exports.ox_inventory:Items(item) ~= nil
    end

    if Framework.name == 'qbox' then
        local ok, items = pcall(function() return exports.qbx_core:GetItems() end)
        if ok and items then return items[item] ~= nil end
    end

    if Framework.core and Framework.core.Shared.Items then
        return Framework.core.Shared.Items[item] ~= nil
    end

    return true
end

if Config.Debug then
    print(('^2[XS-DoorLock]^0 inventory bridge loaded (%s)'):format(Inv.name or 'none'))
end
