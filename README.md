# Cherry Grade

Grade control for excavator mods in the Steam game Dirt Town, with an on-screen menu you can click.

Made by Cherry, with help from Claude.

## What it does

- Reads the bucket's own cutting edge, and learns where it is on buckets it doesn't know
- Lifts the boom to keep the edge from going under the grade
- Leaves your levers and hydraulic speed alone until the edge would go too deep
- Follows the game's grade sticks, or a level, slope, V drain or flat-bottom drain you set from the seat
- Auto tilt for tilt hitches and tiltrotators
- Works with two-piece (VA) booms

Fast, rough stick work can still dig a few centimetres under, and more when slewing hard into a slope.

## What's in here

- `overlay/` - the on-screen menu: a plain text PowerShell script, no .exe
- `grade/cherry_grade.luau` - the grade itself and its menu
- `grade/example_machine.luau` - how to join it to your own excavator
- `grade/controls.toml` - the three controls to paste into your item file

There are no machine models, textures or sounds in here. Those are not part of this project.

## Use the menu

- Needs Windows, and an excavator mod with Cherry Grade in it
- Download this project and open `overlay`
- Double click `Start Cherry Grade.bat`, and run the game borderless or windowed
- Sit in the excavator and press P
- `overlay/READ ME.txt` has the controls and how to dig a drain

## Put it in your own mod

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

## Licence

- MIT, see `LICENSE`. It covers the files in this project only, not any Dirt Town mod or model
- Not made by or connected to the makers of Dirt Town, Caterpillar or Trimble
