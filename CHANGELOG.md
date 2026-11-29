# Changelog

## [1.0.2] — 2026-11-29

- Wall devices now show up inside buildings once placed
- The button's intercom panel sits flat on the wall instead of sticking out
- Saving says so when a wall device is too far from the door, instead of dropping it
- The console reminds you to save after placing a wall device

Replace everything except your config.lua. No SQL to run.

## [1.0.1] — 2026-11-29

- Keypads and card readers for gates no longer say the door is too far
- The button lock can be put on the wall too, as an intercom panel

Replace everything except your config.lua. No SQL to run.

## [1.0.0] — 2026-10-08

First release.

- Admin console with every building on a satellite map, a table of its doors and a door editor
- Scan a building: every door near you is numbered in the world, double doors are paired, and you set them up together
- Add one door by aiming at it. The box round it shows if it is a door, might not be one, or is already set up
- New doors in a building start with the last door's lock and people
- Seven locks: key, keycard, keypad, combination padlock, fingerprint, eye scanner and button, each with its own screen
- Access by job and rank, gang and rank, named players or everyone, with an on-duty option
- People on the list can skip the code, card or key, or still have to use it, set per door
- Keys and keycards are items. Change a lock and every old copy stops working
- Building keycards that open every card door in a building
- Keypads and padlocks lock out after too many wrong codes, with an alarm
- Lockpicking on the locks you choose, with an ox_lib skill check
- Works with ox_target, qb-target, sleepless_interact, interact or qtarget, or E and G without one
- Wall devices: a keypad, card reader or scanner prop next to the door
- Single, double, sliding, double sliding and garage doors, plus vault doors and barrier arms that turn
- Doors can lock themselves after a set time
- Doors remember if they were locked across restarts
- /doordiag prints what the script found and why the nearest door does or does not open for you
