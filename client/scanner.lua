Scanner = { results = nil, focus = nil }

local drawing = false

local function hinted(name)
    for _, hint in ipairs(Config.Scanner.nameHints or {}) do
        if name:find(hint, 1, true) then return true end
    end
    return false
end

local function shaped(model)
    local min, max = GetModelDimensions(model)
    local sx, sy, sz = max.x - min.x, max.y - min.y, max.z - min.z
    local S = Config.Scanner
    local width, depth = math.max(sx, sy), math.min(sx, sy)
    return sz >= S.minHeight and sz <= S.maxHeight and width >= S.minWidth and width <= S.maxWidth and depth <= S.maxDepth
end

local function guessType(name)
    name = name or ''
    if name:find('garage', 1, true) or name:find('shutter', 1, true) or name:find('roller', 1, true) then return 'garage' end
    if name:find('vault', 1, true) then return 'vault' end
    if name:find('barrier', 1, true) or name:find('barier', 1, true) then return 'barrier' end
    if name:find('slid', 1, true) then return 'sliding' end
    return 'single'
end

function GuessDoorType(name)
    return guessType(string.lower(name or ''))
end

local function angleBetween(a, b)
    return math.abs(((a - b + 180.0) % 360.0) - 180.0)
end

local function sideBySide(a, b)
    local dist = #(a.at - b.at)
    if math.abs(a.at.z - b.at.z) > 0.35 or dist < 0.8 or dist > 4.2 then return false end

    local r = math.rad(a.h)
    local forward = vector3(-math.sin(r), math.cos(r), 0.0)
    local offset = b.at - a.at
    local along = math.abs(offset.x * forward.x + offset.y * forward.y)
    if along > 0.5 then return false end

    local turn = angleBetween(a.h, b.h)
    if turn > 150.0 then return true end
    return turn < 20.0 and a.model ~= b.model
end

local function setOutlines(list, on)
    for _, leaf in ipairs(list or {}) do
        if leaf.entity and DoesEntityExist(leaf.entity) then SetEntityDrawOutline(leaf.entity, on) end
    end
end

local function text3d(at, str, r, g, b)
    SetDrawOrigin(at.x, at.y, at.z, 0)
    SetTextScale(0.0, 0.36)
    SetTextFont(4)
    SetTextColour(r, g, b, 235)
    SetTextOutline()
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(str)
    EndTextCommandDisplayText(0.0, 0.0)
    ClearDrawOrigin()
end

local function startDrawing()
    if drawing then return end
    drawing = true
    CreateThread(function()
        while drawing and Scanner.results do
            for i, found in ipairs(Scanner.results) do
                local c = found.center
                local on = found.checked
                text3d(vector3(c.x, c.y, c.z + 0.35), ('%d'):format(i), on and 62 or 160, on and 224 or 168, on and 176 or 180)
                DrawMarker(28, c.x, c.y, c.z, 0, 0, 0, 0, 0, 0, 0.09, 0.09, 0.09, on and 62 or 160, on and 224 or 168, on and 176 or 180, 200, false, false, 2, false, nil, nil, false)
            end
            Wait(0)
        end
        drawing = false
    end)
end

function Scanner.Run()
    Scanner.Clear()

    local here = GetEntityCoords(PlayerPedId())
    local radius = Config.Scanner.radius or 30.0
    local raw = {}

    for _, obj in ipairs(GetGamePool('CObject')) do
        if DoesEntityExist(obj) and not Devices.IsDevice(obj) and not IsEntityAttached(obj) then
            local at = GetEntityCoords(obj)
            if #(at - here) <= radius and not ClientDoors.FindByEntity(obj) then
                local model = GetEntityModel(obj)
                if shaped(model) then
                    local name = string.lower(GetEntityArchetypeName(obj) or '')
                    local registered = DidHit((DoorSystemFindExistingDoor(at.x, at.y, at.z, model)))
                    raw[#raw + 1] = {
                        entity = obj, model = model, name = name, at = at,
                        h = GetEntityHeading(obj), sure = registered or hinted(name),
                    }
                end
            end
        end
    end

    for _, leaf in ipairs(raw) do
        if leaf.sure then
            local at, heading = ClosedTransform(leaf.entity)
            leaf.at, leaf.h = at, heading
        end
    end

    table.sort(raw, function(a, b) return #(a.at - here) < #(b.at - here) end)

    local used, results = {}, {}
    for i, a in ipairs(raw) do
        if not used[i] then
            used[i] = true
            local leaves = { a }
            for j = i + 1, #raw do
                if not used[j] and raw[j].sure == a.sure and sideBySide(a, raw[j]) then
                    used[j] = true
                    leaves[2] = raw[j]
                    break
                end
            end

            local entities, cx, cy, cz = {}, 0.0, 0.0, 0.0
            for k, leaf in ipairs(leaves) do
                local c = DoorCentroid(leaf.model, leaf.at, leaf.h)
                cx, cy, cz = cx + c.x, cy + c.y, cz + c.z
                entities[k] = { model = leaf.model, x = leaf.at.x, y = leaf.at.y, z = leaf.at.z, h = leaf.h }
            end
            local n = #leaves

            results[#results + 1] = {
                name = ('Door %d'):format(#results + 1),
                type = n == 2 and 'double' or guessType(a.name),
                sure = a.sure,
                checked = a.sure,
                archetype = a.name ~= '' and a.name or tostring(a.model),
                distance = math.floor(#(a.at - here) * 10 + 0.5) / 10,
                entities = entities,
                center = { x = cx / n, y = cy / n, z = cz / n },
                leaves = leaves,
            }
        end
    end

    Scanner.results = results
    startDrawing()

    local out = {}
    for i, r in ipairs(results) do
        out[i] = {
            name = r.name, type = r.type, sure = r.sure, checked = r.checked,
            archetype = r.archetype, distance = r.distance,
            entities = r.entities, center = r.center,
        }
    end
    return out
end

function Scanner.SetChecked(index, checked)
    local found = Scanner.results and Scanner.results[tonumber(index) or 0]
    if found then found.checked = checked == true end
end

function Scanner.Focus(index)
    if Scanner.focus then setOutlines(Scanner.focus.leaves, false) end
    Scanner.focus = Scanner.results and Scanner.results[tonumber(index) or 0] or nil
    if Scanner.focus then
        SetEntityDrawOutlineColor(255, 195, 92, 255)
        setOutlines(Scanner.focus.leaves, true)
    end
end

function Scanner.Clear()
    if Scanner.focus then setOutlines(Scanner.focus.leaves, false) end
    Scanner.focus = nil
    Scanner.results = nil
    drawing = false
end
