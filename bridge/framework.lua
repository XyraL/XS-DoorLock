if not IsDuplicityVersion() and type(RegisterNUICallback) == 'function' then
    local registerNui = RegisterNUICallback

    RegisterNUICallback = function(name, handler)
        return registerNui(name, function(data, cb)
            CreateThread(function()
                handler(data, function(payload, ...)
                    if payload == nil then payload = false end
                    cb(payload, ...)
                end)
            end)
        end)
    end
end

Framework = { name = nil, core = nil }

if not Config then
    print(('^1[XS-DoorLock]^0 config.lua did not load, so this resource cannot start.\n'
        .. '  Almost always start order. In server.cfg, these must come first:\n'
        .. '    ensure ox_lib\n'
        .. '    ensure oxmysql\n'
        .. '    ensure %s'):format(GetCurrentResourceName()))
    return
end

local forced = Config.Bridges and Config.Bridges.framework or 'auto'

if forced == 'qbox' or (forced == 'auto' and GetResourceState('qbx_core') == 'started') then
    Framework.name = 'qbox'
elseif forced == 'qbcore' or (forced == 'auto' and GetResourceState('qb-core') == 'started') then
    Framework.name = 'qbcore'
    Framework.core = exports['qb-core']:GetCoreObject()
else
    print('^1[XS-DoorLock]^0 No supported framework found. Start qbx_core or qb-core before XS-DoorLock.')
end

local IS_SERVER = IsDuplicityVersion()

local function gradeLevel(grade)
    if type(grade) == 'table' then return tonumber(grade.level) or 0 end
    return tonumber(grade) or 0
end

local function fullName(ci)
    ci = ci or {}
    local name = ('%s %s'):format(ci.firstname or '', ci.lastname or ''):gsub('^%s+', ''):gsub('%s+$', '')
    return name
end

local function sortedGrades(grades)
    local out = {}
    for level, grade in pairs(grades or {}) do
        out[#out + 1] = { level = tonumber(level) or 0, label = type(grade) == 'table' and (grade.name or grade.label) or tostring(grade) }
    end
    table.sort(out, function(a, b) return a.level < b.level end)
    return out
end

local function groupList(source)
    local out = {}
    for name, data in pairs(source or {}) do
        out[#out + 1] = { name = name, label = data.label or name, grades = sortedGrades(data.grades) }
    end
    table.sort(out, function(a, b) return a.label:lower() < b.label:lower() end)
    return out
end

if IS_SERVER then
    function Framework.GetPlayer(src)
        if Framework.name == 'qbox' then
            return exports.qbx_core:GetPlayer(src)
        elseif Framework.core then
            return Framework.core.Functions.GetPlayer(src)
        end
    end

    function Framework.GetCitizenId(src)
        local player = Framework.GetPlayer(src)
        return player and player.PlayerData.citizenid or nil
    end

    function Framework.GetName(src)
        local player = Framework.GetPlayer(src)
        if not player then return nil end
        return fullName(player.PlayerData.charinfo)
    end

    function Framework.GetJob(src)
        local player = Framework.GetPlayer(src)
        local j = player and player.PlayerData.job
        if not j then return nil end
        return { name = j.name, grade = gradeLevel(j.grade), onDuty = j.onduty ~= false, label = j.label }
    end

    function Framework.GetGang(src)
        local player = Framework.GetPlayer(src)
        local g = player and player.PlayerData.gang
        if not g or not g.name or g.name == 'none' then return nil end
        return { name = g.name, grade = gradeLevel(g.grade), label = g.label }
    end

    function Framework.Jobs()
        if Framework.name == 'qbox' then return groupList(exports.qbx_core:GetJobs()) end
        if Framework.core then return groupList(Framework.core.Shared.Jobs) end
        return {}
    end

    function Framework.Gangs()
        local list
        if Framework.name == 'qbox' then
            list = groupList(exports.qbx_core:GetGangs())
        elseif Framework.core then
            list = groupList(Framework.core.Shared.Gangs)
        else
            list = {}
        end
        for i = #list, 1, -1 do
            if list[i].name == 'none' then table.remove(list, i) end
        end
        return list
    end

    function Framework.OnlinePlayers()
        local out = {}
        for _, sid in ipairs(GetPlayers()) do
            local src = tonumber(sid)
            local citizenid = Framework.GetCitizenId(src)
            if citizenid then
                out[#out + 1] = { src = src, citizenid = citizenid, name = Framework.GetName(src) or GetPlayerName(src) }
            end
        end
        table.sort(out, function(a, b) return a.src < b.src end)
        return out
    end

    function Framework.SearchCharacters(query)
        query = tostring(query or ''):gsub('[%%_\\]', ''):sub(1, 40)
        if #query < 2 then return {} end

        local rows = MySQL.query.await(
            'SELECT citizenid, charinfo FROM players WHERE citizenid LIKE ? OR charinfo LIKE ? LIMIT 25',
            { query .. '%', '%' .. query .. '%' }) or {}

        local out = {}
        for _, row in ipairs(rows) do
            out[#out + 1] = { citizenid = row.citizenid, name = fullName(json.decode(row.charinfo or '{}')) }
        end
        return out
    end

    function Framework.IsAdmin(src)
        local A = Config.Admin or {}
        if A.acePermission and IsPlayerAceAllowed(src, A.acePermission) then return true end

        local license = GetPlayerIdentifierByType(src, 'license')
        for _, lic in ipairs(A.licenses or {}) do
            if license == lic then return true end
        end

        for _, g in ipairs(A.groups or {}) do
            if Framework.name == 'qbox' then
                if IsPlayerAceAllowed(src, 'group.' .. g) then return true end
                local ok, allowed = pcall(function() return exports.qbx_core:HasPermission(src, g) end)
                if ok and allowed then return true end
            elseif Framework.core then
                if Framework.core.Functions.HasPermission(src, g) then return true end
            end
        end
        return false
    end

end

function Framework.Notify(...)
    local args = { ... }
    if IS_SERVER then
        local src, msg, kind = args[1], args[2], args[3]
        if not src or src <= 0 then return end
        TriggerClientEvent('ox_lib:notify', src, {
            description = msg,
            type = kind or 'inform',
            position = Config.Notify and Config.Notify.position,
            duration = Config.Notify and Config.Notify.duration,
        })
        return
    end

    lib.notify({
        description = args[1],
        type = args[2] or 'inform',
        position = Config.Notify and Config.Notify.position,
        duration = Config.Notify and Config.Notify.duration,
    })
end

if Config.Debug then
    print(('^2[XS-DoorLock]^0 framework bridge loaded (%s) on %s'):format(
        Framework.name or 'none', IS_SERVER and 'server' or 'client'))
end
