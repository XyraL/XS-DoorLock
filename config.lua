Config = {}

Config.Locale = 'en'
Config.Debug = false

Config.Bridges = {
    framework = 'auto', -- 'auto', 'qbox' or 'qbcore'
    inventory = 'auto', -- 'auto', 'ox_inventory', 'qb-inventory', 'qs-inventory', 'ps-inventory', 'lj-inventory', 'codem-inventory' or 'core_inventory'
    target = 'none',    -- 'none' draws a lock on the door and uses the interact key. 'ox_target' or 'qb-target' put doors on your target eye instead
}

Config.Admin = {
    command = 'doors',                  -- opens the admin console
    acePermission = 'xs.doorlock.admin', -- add_ace group.admin xs.doorlock.admin allow
    groups = { 'admin', 'god' },        -- framework permission groups that can open the console
    licenses = {},                      -- 'license:...' identifiers that can always open it
    openAnyDoor = false,                -- admins can open every door, even ones they are not on the list for
}

Config.Interact = {
    key = 'E',            -- default key to use a door. Players can change it in Settings > Key Bindings > FiveM
    pickKey = 'G',        -- default key to pick a lock when you carry a lockpick
    showDistance = 5.0,   -- the lock icon shows inside this many metres
    defaultReach = 2.0,   -- how close new doors need you to be
    prompt = 'icon',      -- 'icon' draws a lock on the door, 'text' uses the help text in the corner
    animation = true,
}

-- pickable: what new doors with this lock start with. Each door can change it in the console.
-- device: the prop put on the wall next to the door. false for none. Any prop name works.
Config.Locks = {
    key         = { pickable = true,  device = false },
    keycard     = { pickable = false, device = 'hei_prop_hei_securitypanel' },
    keypad      = { pickable = false, device = 'prop_ld_keypad_01' },
    padlock     = { pickable = true,  device = 'prop_cs_padlock' },
    fingerprint = { pickable = false, device = 'ch_prop_fingerprint_scanner_01a' },
    eye         = { pickable = false, device = 'ch_prop_fingerprint_scanner_01b' },
    button      = { pickable = false, device = false },
}

Config.Codes = {
    keypadMin = 4,      -- shortest keypad code
    keypadMax = 8,      -- longest keypad code
    padlockDigits = 4,  -- wheels on a combination padlock
    lockoutTries = 3,   -- wrong codes in a row before the keypad locks itself (new doors start with this)
    lockoutSeconds = 60,
}

Config.Items = {
    key = 'xs_doorkey',
    keycard = 'xs_keycard',
    -- Any item here can pick a lock. breakChance is the percent it breaks on a failed attempt.
    -- difficulty is the ox_lib skill check: 'easy', 'medium' or 'hard', one entry per round.
    lockpicks = {
        lockpick = { breakChance = 30, difficulty = { 'easy', 'medium', 'medium' } },
        advancedlockpick = { breakChance = 10, difficulty = { 'easy', 'easy', 'medium' } },
    },
}

Config.Doors = {
    rememberState = true, -- doors stay how they were left across restarts. false puts every door back to its default
    swingRate = 10.0,     -- how fast an open swinging door shuts when it locks
    autoRate = 1.0,       -- speed of sliding and garage doors
}

Config.Sounds = {
    enabled = true,
    volume = 0.5,  -- 0.0 to 1.0
    range = 14.0,  -- metres
}

Config.Scanner = {
    radius = 30.0,
    -- A scanned prop counts as a door when its name has one of these in it...
    nameHints = { 'door', 'gate', 'dr_', '_dr', 'garage', 'shutter', 'barrier', 'grille', 'cell', 'vault', 'entrance' },
    -- ...or when it is shaped like one (metres).
    minHeight = 1.7,
    maxHeight = 7.0,
    minWidth = 0.6,
    maxWidth = 8.0,
    maxDepth = 0.6,
}

Config.Notify = {
    position = 'top-right',
    duration = 3500,
}
