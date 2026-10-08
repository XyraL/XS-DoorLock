Db = { ready = false }

local TABLES = {
    [[
        CREATE TABLE IF NOT EXISTS `xs_doorlock_buildings` (
            `id`           INT          NOT NULL AUTO_INCREMENT,
            `name`         VARCHAR(64)  NOT NULL,
            `lock_version` INT          NOT NULL DEFAULT 1,
            `created_at`   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (`id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]],
    [[
        CREATE TABLE IF NOT EXISTS `xs_doorlock_doors` (
            `id`          INT          NOT NULL AUTO_INCREMENT,
            `building_id` INT                   DEFAULT NULL,
            `name`        VARCHAR(64)  NOT NULL,
            `data`        LONGTEXT     NOT NULL,
            `locked`      TINYINT(1)   NOT NULL DEFAULT 1,
            `created_at`  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
            `updated_at`  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`id`),
            KEY `idx_building` (`building_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]],
}

function Db.Setup()
    for _, statement in ipairs(TABLES) do
        local ok, err = pcall(MySQL.query.await, statement)
        if not ok then
            print(('^1[XS-DoorLock]^0 could not create a table: %s'):format(tostring(err)))
            return false
        end
    end
    Db.ready = true
    return true
end

function Db.Buildings()
    return MySQL.query.await('SELECT id, name, lock_version FROM xs_doorlock_buildings ORDER BY id') or {}
end

function Db.Doors()
    return MySQL.query.await('SELECT id, building_id, name, data, locked FROM xs_doorlock_doors ORDER BY id') or {}
end

function Db.InsertBuilding(name)
    return MySQL.insert.await('INSERT INTO xs_doorlock_buildings (name) VALUES (?)', { name })
end

function Db.UpdateBuilding(building)
    MySQL.update.await('UPDATE xs_doorlock_buildings SET name = ?, lock_version = ? WHERE id = ?',
        { building.name, building.lockVersion, building.id })
end

function Db.DeleteBuilding(id)
    MySQL.update.await('DELETE FROM xs_doorlock_buildings WHERE id = ?', { id })
end

function Db.InsertDoor(building, name, data, locked)
    return MySQL.insert.await('INSERT INTO xs_doorlock_doors (building_id, name, data, locked) VALUES (?, ?, ?, ?)',
        { building, name, data, locked and 1 or 0 })
end

function Db.UpdateDoor(id, building, name, data, locked)
    MySQL.update.await('UPDATE xs_doorlock_doors SET building_id = ?, name = ?, data = ?, locked = ? WHERE id = ?',
        { building, name, data, locked and 1 or 0, id })
end

function Db.DeleteDoor(id)
    MySQL.update.await('DELETE FROM xs_doorlock_doors WHERE id = ?', { id })
end

function Db.SaveState(id, locked)
    MySQL.update('UPDATE xs_doorlock_doors SET locked = ? WHERE id = ?', { locked and 1 or 0, id })
end
