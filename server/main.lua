CreateThread(function()
    if not Db.Setup() then
        print('^1[XS-DoorLock]^0 The tables could not be made, so no doors were loaded. Check your oxmysql connection.')
        return
    end

    Doors.Load()
    ValidateConfig()

    local doors, buildings = Doors.Count()
    print(('^2[XS-DoorLock]^0 %d door%s in %d building%s. Framework: %s. Inventory: %s.'):format(
        doors, doors == 1 and '' or 's', buildings, buildings == 1 and '' or 's',
        Framework.name or 'none', Inv.name or 'none'))

    TriggerClientEvent('XS-DoorLock:client:doors', -1, Doors.PublicList())
end)

lib.callback.register('XS-DoorLock:server:doors', function()
    local waited = 0
    while not Doors.ready and waited < 15000 do
        Wait(100)
        waited = waited + 100
    end
    return Doors.PublicList()
end)

lib.callback.register('XS-DoorLock:server:use', function(src, id)
    return Access.Use(src, id)
end)

lib.callback.register('XS-DoorLock:server:code', function(src, id, code)
    return Access.Code(src, id, code)
end)

lib.callback.register('XS-DoorLock:server:canPick', function(src, id)
    local door = Doors.Get(id)
    if not door then return false end
    return (Access.CanPick(src, door)) == true
end)

lib.callback.register('XS-DoorLock:server:pickStart', function(src, id)
    return Access.PickStart(src, id)
end)

lib.callback.register('XS-DoorLock:server:pickEnd', function(src, id, token, success)
    return Access.PickEnd(src, id, token, success)
end)

lib.callback.register('XS-DoorLock:server:isAdmin', function(src)
    return Framework.IsAdmin(src)
end)

local function say(src, text)
    print('^5[XS-DoorLock]^0 ' .. text)
    if src and src > 0 then
        TriggerClientEvent('chat:addMessage', src, { args = { 'XS-DoorLock', text } })
    end
end

RegisterCommand('doordiag', function(src)
    if src > 0 and not Framework.IsAdmin(src) then return end

    local doors, buildings = Doors.Count()
    say(src, ('framework=%s inventory=%s doors=%d buildings=%d remember=%s'):format(
        Framework.name or 'none', Inv.name or 'none', doors, buildings, tostring(Config.Doors.rememberState)))
    say(src, ('items: %s=%s %s=%s'):format(
        Config.Items.key, tostring(Inv.Exists(Config.Items.key)),
        Config.Items.keycard, tostring(Inv.Exists(Config.Items.keycard))))

    if src <= 0 then return end
    TriggerClientEvent('XS-DoorLock:client:diag', src)

    local job, gang = Framework.GetJob(src), Framework.GetGang(src)
    say(src, ('you: citizenid=%s job=%s grade=%s duty=%s gang=%s grade=%s'):format(
        tostring(Framework.GetCitizenId(src)),
        job and job.name or '-', job and job.grade or '-', job and tostring(job.onDuty) or '-',
        gang and gang.name or '-', gang and gang.grade or '-'))

    local ped = GetPlayerPed(src)
    local at = ped ~= 0 and GetEntityCoords(ped) or nil
    if not at then
        say(src, 'cannot read your position on the server. Is OneSync on?')
        return
    end

    local best, bestDist
    for _, door in pairs(Doors.list) do
        local p = Doors.Point(door)
        local dist = #(at - vector3(p.x, p.y, p.z))
        if not bestDist or dist < bestDist then best, bestDist = door, dist end
    end

    if not best then
        say(src, 'no doors yet. Open the console with /' .. Config.Admin.command)
        return
    end

    local hasKey, staleKey = Access.Carries(src, best, 'key')
    local hasCard, staleCard = Access.Carries(src, best, 'keycard')
    local canPick, why = Access.CanPick(src, best)
    say(src, ('nearest: #%d %s (%.1fm, reach %.1f) lock=%s %s'):format(
        best.id, best.name, bestDist, best.reach or 0, best.lock, best.state and 'locked' or 'open'))
    say(src, ('on list=%s%s key=%s%s card=%s%s pick=%s'):format(
        tostring(Access.OnList(src, best)), Access.Strict(best) and ' (still uses the lock)' or '',
        tostring(hasKey), staleKey and ' (old)' or '',
        tostring(hasCard), staleCard and ' (old)' or '',
        canPick and 'yes' or tostring(why)))
end, false)

local function setBuilding(buildingId, locked)
    local count = 0
    for id, door in pairs(Doors.list) do
        if door.building == buildingId then
            Doors.SetState(id, locked, nil, 'script')
            count = count + 1
        end
    end
    return count
end

local function editAccess(id, edit)
    local door = Doors.Get(id)
    if not door then return false end
    local input = Doors.Admin(door)
    edit(input.access)
    local clean = Doors.Clean(input, door)
    return clean and Doors.Update(door.id, clean) ~= nil or false
end

exports('GetDoor', function(id)
    local door = Doors.Get(id)
    return door and Doors.Admin(door) or nil
end)

exports('GetDoors', function()
    return Doors.AdminList()
end)

exports('GetDoorByName', function(name)
    for _, door in pairs(Doors.list) do
        if door.name == name then return Doors.Admin(door) end
    end
    return nil
end)

exports('IsLocked', function(id)
    local door = Doors.Get(id)
    if not door then return nil end
    return door.state
end)

exports('SetLocked', function(id, locked)
    return Doors.SetState(tonumber(id), locked == true, nil, 'script')
end)

exports('SetBuildingLocked', function(buildingId, locked)
    return setBuilding(tonumber(buildingId), locked == true)
end)

exports('GiveKey', function(src, id)
    local door = Doors.Get(id)
    return door and Keys.GiveKey(src, door) or false
end)

exports('GiveCard', function(src, id)
    local door = Doors.Get(id)
    return door and Keys.GiveCard(src, door) or false
end)

exports('ChangeLock', function(id)
    local door = Doors.Get(id)
    return door and Keys.ChangeLock(door) or false
end)

exports('SetCode', function(id, code)
    local door = Doors.Get(id)
    if not door or not LockTypes.code[door.lock] then return false end
    local input = Doors.Admin(door)
    input.code = tostring(code or '')
    local clean = Doors.Clean(input, door)
    return clean and Doors.Update(door.id, clean) ~= nil or false
end)

exports('AddCivilian', function(id, citizenid, name)
    return editAccess(id, function(access)
        access.civilians[#access.civilians + 1] = { citizenid = citizenid, name = name or citizenid }
    end)
end)

exports('RemoveCivilian', function(id, citizenid)
    return editAccess(id, function(access)
        for i = #access.civilians, 1, -1 do
            if access.civilians[i].citizenid == citizenid then table.remove(access.civilians, i) end
        end
    end)
end)
