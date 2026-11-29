Config = {}

Config.Locale = 'en'
Config.Debug = false

Config.Bridges = {
    framework = 'auto', -- 'auto', 'qbox' or 'qbcore'
    inventory = 'auto', -- 'auto', 'ox_inventory', 'qb-inventory', 'qs-inventory', 'ps-inventory', 'lj-inventory', 'codem-inventory' or 'core_inventory'
    -- 'auto' puts doors on the first target that is running: ox_target, qb-target, sleepless_interact, interact or qtarget.
    -- Name one of those to force it, or 'none' to use the keys below instead.
    target = 'auto',
}

Config.Admin = {
    command = 'doors',                  -- opens the admin console
    acePermission = 'xs.doorlock.admin', -- add_ace group.admin xs.doorlock.admin allow
    groups = { 'admin', 'god' },        -- framework permission groups that can open the console
    licenses = {},                      -- 'license:...' identifiers that can always open it
    openAnyDoor = false,                -- admins can open every door, even ones they are not on the list for
}

Config.Interact = {
    keys = 'auto',        -- 'auto' only uses the keys when no target is running. true keeps them on next to a target. false turns them off
    key = 'E',            -- default key to use a door. Players can change it in Settings > Key Bindings > FiveM
    pickKey = 'G',        -- default key to pick a lock when you carry a lockpick
    icon = true,          -- a small lock on each door that shows if it is locked or open
    showDistance = 5.0,   -- the lock icon shows inside this many metres
    defaultReach = 2.0,   -- how close new doors need you to be
    animation = true,
}

-- pickable: what new doors with this lock start with. Each door can change it in the console.
-- strict: what new doors start with for "Still use the lock". When it is on, people on the door's list
--         still type the code, swipe a card or use the key, and nobody off the list gets in.
--         Each door can change it in the console.
-- device: the prop put on the wall next to the door. false for none. Any prop name works.
Config.Locks = {
    key         = { pickable = true,  strict = false, device = false },
    keycard     = { pickable = false, strict = false, device = 'hei_prop_hei_securitypanel' },
    keypad      = { pickable = false, strict = false, device = 'prop_ld_keypad_01' },
    padlock     = { pickable = true,  strict = false, device = 'prop_cs_padlock' },
    fingerprint = { pickable = false, device = 'ch_prop_fingerprint_scanner_01a' },
    eye         = { pickable = false, device = 'ch_prop_fingerprint_scanner_01b' },
    button      = { pickable = false, device = 'v_corp_cd_intercom' },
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
