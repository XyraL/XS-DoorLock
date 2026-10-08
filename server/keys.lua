Keys = {}

local function buildingName(door)
    local building = door.building and Doors.buildings[door.building]
    return building and building.name or Text('no_building')
end

function Keys.GiveKey(target, door)
    local metadata = {
        door = door.id,
        lock = door.lockVersion,
        label = Text('key_label', { door = door.name }),
        description = Text('key_description', { building = buildingName(door), door = door.name }),
    }
    if not Inv.Add(target, Config.Items.key, 1, metadata) then return false end

    door.keysMade = (door.keysMade or 0) + 1
    Doors.Persist(door)
    Framework.Notify(target, Text('given_key', { door = door.name }), 'success')
    return true
end

function Keys.GiveCard(target, door)
    local metadata = {
        door = door.id,
        lock = door.lockVersion,
        label = Text('card_label', { door = door.name }),
        description = Text('card_description', { building = buildingName(door), door = door.name }),
    }
    if not Inv.Add(target, Config.Items.keycard, 1, metadata) then return false end

    door.cardsMade = (door.cardsMade or 0) + 1
    Doors.Persist(door)
    Framework.Notify(target, Text('given_card', { door = door.name }), 'success')
    return true
end

function Keys.GiveBuildingCard(target, building)
    local metadata = {
        building = building.id,
        lock = building.lockVersion,
        label = Text('card_label', { door = building.name }),
        description = building.name,
    }
    if not Inv.Add(target, Config.Items.keycard, 1, metadata) then return false end
    Framework.Notify(target, Text('given_card', { door = building.name }), 'success')
    return true
end

function Keys.ChangeLock(door)
    door.lockVersion = (door.lockVersion or 1) + 1
    door.keysMade = 0
    door.cardsMade = 0
    Doors.Persist(door)
    return door.lockVersion
end
