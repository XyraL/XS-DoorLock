<h1 align="center">XS-DoorLock</h1>

<p align="center">Door locks for <strong>QBox</strong> and <strong>QBCore</strong>. Seven kinds of lock, job, gang and civilian access, and a door scanner.</p>

<p align="center">
  <a href="https://github.com/XyraL/XS-DoorLock/releases"><img src="https://img.shields.io/github/v/release/XyraL/XS-DoorLock?style=flat-square&color=3ee0b0&label=release" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/framework-QBox%20%7C%20QBCore-55dcff?style=flat-square" alt="framework">
  <img src="https://img.shields.io/badge/price-free-30d158?style=flat-square" alt="price">
  <a href="https://xyralscripts.dev/docs-xs-doorlock"><img src="https://img.shields.io/badge/docs-xyralscripts.dev-a889ff?style=flat-square" alt="docs"></a>
  <a href="https://discord.gg/XRURAw4TM2"><img src="https://img.shields.io/badge/support-discord-5865F2?style=flat-square" alt="support"></a>
</p>

<p align="center">
  <a href="https://xyralscripts.dev/xs-doorlock">Website</a> &nbsp;·&nbsp;
  <a href="https://xyralscripts.dev/docs-xs-doorlock">Setup guide</a> &nbsp;·&nbsp;
  <a href="https://xyralscripts.dev/demos/xs-doorlock/">Live demo</a> &nbsp;·&nbsp;
  <a href="https://github.com/XyraL/XS-DoorLock/releases">Releases</a> &nbsp;·&nbsp;
  <a href="https://discord.gg/XRURAw4TM2">Discord</a>
</p>

---

XS-DoorLock locks any door on your map, set up in game from one admin console. Every door gets a lock, and the lock decides how people get in: a key, a keycard, a keypad, a combination padlock, a fingerprint reader, an eye scanner or a plain button. Who can open it is always the same list of jobs, gangs and named civilians.

Walk into a building, press Scan building, and every door around you shows up numbered in the world, with double doors already paired. Tick the ones you want, give them one set of rules, and they are live for every player.

## Features

- QBox and QBCore support
- Admin console with every building on a satellite map, a table of its doors and a door editor
- Door scanner: finds the doors in a building, pairs double doors, sets them all up at once
- Seven locks, each with its own screen when a player uses it
- Access by job and rank, gang and rank, named civilians, or everyone, with an on-duty option
- People on the list can skip the key, card or code, or still have to use it, per door
- Keys and keycards as items. Change a lock and every old copy stops working
- Building keycards that open every keycard door in a building
- Keypads and padlocks lock out after too many wrong codes, with an alarm
- Lockpicking on the locks you choose, with an ox_lib skill check
- Works with ox_target, qb-target, sleepless_interact, interact or qtarget, or plain keys without one
- Wall devices: a keypad, card reader or scanner prop goes on the wall next to the door
- Single, double, sliding, double sliding and garage doors, plus vault doors and barrier arms that turn
- Auto-lock, sounds, reach, hidden doors, and doors that stay open while unlocked
- Doors remember if they were locked across restarts
- Only admins set doors up, including business doors

## Requirements

- [qbx_core](https://github.com/Qbox-project/qbx_core) or [qb-core](https://github.com/qbcore-framework/qb-core)
- [ox_lib](https://github.com/overextended/ox_lib)
- [oxmysql](https://github.com/overextended/oxmysql)
- For keys and keycards: ox_inventory, qb-inventory, qs-inventory, ps-inventory or lj-inventory
- Optional: a target. ox_target, qb-target, sleepless_interact, interact and qtarget are picked up on their own

## Install

1. Drop `XS-DoorLock` into your resources folder.
2. Add it to `server.cfg` after its dependencies:
   ```
   ensure ox_lib
   ensure oxmysql
   ensure XS-DoorLock
   ```
3. Give your staff the console:
   ```
   add_ace group.admin xs.doorlock.admin allow
   ```
4. Add the two items. Paste `items/ox_inventory.lua` or `items/qb_core.lua` into your items file, and copy the pictures from `inventory_images` into your inventory's image folder.
5. Restart the server. The tables are made on first start.

Turn off any other door lock on the same doors. Two door locks on one door fight each other.

## Setting up doors

Type `/doors` to open the console.

- **Scan building**: stand in the building and press it. Every door near you is numbered in the world. Untick anything that is not a door, rename them if you like, set the lock and who can open them, then add them all.
- **Add door**: pick the kind of door, then aim at it and press Enter. Double doors need both halves. The door you aim at gets a coloured box: green is a door, yellow might not be one, red is already set up.
- **New doors copy the last one.** Adding or scanning doors in a building starts them with the lock, code and people of the last door you added there. Press **Start blank** to clear it.
- **Pick a door** in the list or on the map to change it. Save when you are done.

The lock and who can open it are the two things every door needs. The rest has sensible defaults.

## Using doors

With a target running, every door goes on it. Players aim at the door, or at its keypad or scanner, and pick the option: **Enter code**, **Scan finger**, **Swipe card**, **Unlock**, and **Pick the lock** when they carry a lockpick. ox_target, qb-target, sleepless_interact, interact and qtarget are found on their own. Set `Config.Bridges.target` to force one, or to `'none'`.

Without a target, players walk up to a door and press **E**, or **G** to pick the lock. Both can be rebound in Settings > Key Bindings > FiveM. `Config.Interact.keys = true` keeps the keys on next to a target too.

A small lock on each door shows if it is locked or open. Turn it off with `Config.Interact.icon = false`.

## The locks

| Lock | How it opens | Can be picked |
|---|---|---|
| Key | This door's key, or being on the list | Yes |
| Keycard | A card for this door or its building, or being on the list | No |
| Keypad | The code. People on the list skip it | No |
| Padlock | The combination. People on the list skip it | Yes |
| Fingerprint | Only people on the list | No |
| Eye scanner | Only people on the list | No |
| Button | People on the list press it | No |

Each door can switch picking on or off. The defaults and the wall device for each lock are in `Config.Locks`.

**Still use the lock.** People on a door's list skip its key, card, keypad or padlock. To make them use it too, turn on **Still type the code** under Who can open it (**Still swipe a card**, **Still need the key** or **Still need the combination** on the other locks). Then only people on the list get in, and they need the code, card or key like anyone else. If nobody is on the list, the code, card or key opens it for anyone. New doors start with the `strict` setting in `Config.Locks`.

## Keys and keycards

Open a door with a key or keycard lock and press **Give a key** or **Give a card**. It goes straight into that player's pockets, or yours to hand over.

**Change the lock** makes every key or card made for that door useless. The building menu has **Give a building card**, which opens every keycard door in the building, and **Re-code building cards** to cancel them all.

## Codes

Keypad codes are 4 to 8 digits, padlocks have 4 wheels. Both are in `Config.Codes`. After 3 wrong codes in a row the lock refuses everyone for a minute and the alarm rings. Each door can change the number of tries, the time and the alarm.

## Lockpicking

Carry a lockpick to a door that can be picked and choose **Pick the lock** on the target, or press **G** without one. Players pass an ox_lib skill check to open it. A failed attempt can break the pick. The items, break chance and difficulty are in `Config.Items.lockpicks`.

Using a lockpick from the inventory near a door also works on servers that fire `lockpicks:UseLockpick`.

## Commands

| Command | Who | What |
|---|---|---|
| `/doors` | Admins | Opens the console |
| `/doordiag` | Admins | Prints what the script detected, and why the nearest door does or does not open for you |


## Exports

Server:

```lua
exports['XS-DoorLock']:IsLocked(doorId)
exports['XS-DoorLock']:SetLocked(doorId, true)
exports['XS-DoorLock']:SetBuildingLocked(buildingId, true)
exports['XS-DoorLock']:GetDoor(doorId)
exports['XS-DoorLock']:GetDoors()
exports['XS-DoorLock']:GetDoorByName('Back Room')
exports['XS-DoorLock']:GiveKey(source, doorId)
exports['XS-DoorLock']:GiveCard(source, doorId)
exports['XS-DoorLock']:ChangeLock(doorId)
exports['XS-DoorLock']:SetCode(doorId, '4719')
exports['XS-DoorLock']:AddCivilian(doorId, citizenid, name)
exports['XS-DoorLock']:RemoveCivilian(doorId, citizenid)
```

Client:

```lua
exports['XS-DoorLock']:UseClosestDoor()
exports['XS-DoorLock']:PickClosestDoor()
exports['XS-DoorLock']:GetClosestDoor()
```

## Events

Server events other scripts can listen to:

```lua
AddEventHandler('XS-DoorLock:stateChanged', function(doorId, locked, source, how) end)
AddEventHandler('XS-DoorLock:lockedOut', function(doorId, source, seconds) end)
AddEventHandler('XS-DoorLock:picked', function(doorId, source) end)
```

`how` is `list`, `key`, `keycard`, `code`, `pick`, `admin`, `auto` or `script`.

## Troubleshooting

- **The console does not open.** Check the ace line above, or add your group to `Config.Admin.groups`. `/doordiag` shows what it sees.
- **A door does not open for someone who should get in.** Stand at it and run `/doordiag`. It prints their job, rank, gang and duty, and whether they are on the list.
- **Keys or cards do nothing.** The items are missing from your inventory, or it cannot store item data. The server console says which at start.
- **A door swings back open after locking.** Another door lock is running on the same door. Turn it off for that door.
- **The scan finds furniture.** Untick it. Anything the scan is unsure about starts unticked.
- **A wall device does not show.** That prop is not in your game files. Set another prop name in `Config.Locks`.

## Documentation

Full setup guide, requirements and troubleshooting:
**[xyralscripts.dev/docs-xs-doorlock](https://xyralscripts.dev/docs-xs-doorlock)**

## Support

- **Found a bug?** [Open an issue](https://github.com/XyraL/XS-DoorLock/issues)
- **Need setup help?** [Join the Discord](https://discord.gg/XRURAw4TM2) — check the setup guide first, it usually has the answer

## My other scripts

All free, all source-available.

| Script | What it is |
|---|---|
| **[XS-MultiCharacter](https://github.com/XyraL/XS-MultiCharacter)** | character select for QBox and QBCore — photo cards, a starter kit, an arrival scene and spawn picking over the map. |
| **[XS-MDT](https://github.com/XyraL/XS-MDT)** | multi-department MDT for QBox — police, EMS and fire with live CAD, records, patient care and a live unit map. |
| **[XS-AdminMenu](https://github.com/XyraL/XS-AdminMenu)** | advanced admin suite for QBox and QBCore — player management, bans, reports, inventory tools and entity inspection. |
| **[XS-CriminalTablet](https://github.com/XyraL/XS-CriminalTablet)** | modular criminal device for QBox and QBCore — gang ops, blackmarket and boosting in one encrypted tablet. |
| **[XS-Dispatch](https://github.com/XyraL/XS-Dispatch)** | multi-department live dispatch for QBox and QBCore — responder tracking, priority calls, TAC radio and provider integrations. |
| **[XS-Trucking](https://github.com/XyraL/XS-Trucking)** | civilian trucking job for QBox and QBCore — live route map, truck ownership, fuel and maintenance, and companies. |

## License

Free to use on any server you own or operate, including commercial ones.
**Do not redistribute or resell** — see [LICENSE](LICENSE) for the full terms.
