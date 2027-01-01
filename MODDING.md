# Add Cherry Grade to your own excavator

For modders. To just play with it, see the [main page](README.md).

## Steps

- Paste `grade/controls.toml` into your item file. A machine can have 32 controls at most
- Add two `[[value]]` rows, `tool` and `boom_hand`, and a `[[grade_hold]]` named `hold` with `edge = "pinned"`
- Have the boom ram ask `boom_hand.value`
- In your step script put the top of `example_machine.luau`, then all of `cherry_grade.luau`, then the `step` from the example
- Change the pins, bodies, rams and buckets to your machine's
- Keep the script under 64 KB

## How the menu talks to the game

- Mods can't draw on the screen, so the grade prints short lines to the game's log and the overlay reads them
- `CGM` is the state, `CGR` the menu's lines, `CGV` the design and the bucket, `CGG` the ground
- A click presses F13 to F17 in the game
- It doesn't go online

## The files

- `grade/cherry_grade.luau` - the grade itself and its menu
- `grade/example_machine.luau` - how to join it to your excavator
- `grade/controls.toml` - the three controls
- `overlay/` - the on-screen menu, plain text PowerShell
