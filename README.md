# Cherry Grade

Grade control for excavator mods in the Steam game Dirt Town, with an on-screen menu you can click.

Made by Cherry, with help from Claude.

## How to install

You need Windows, Dirt Town on Steam, and one of Cherry's excavators from the Steam Workshop (CAT 325, 330, 335, 335 VA or 349/352), on its newest version.

1. Subscribe to the excavator on the Workshop
2. On this page press the green **Code** button, then **Download ZIP**
3. Right click the zip and pick **Extract All**. It won't work from inside the zip
4. Set the game to borderless or windowed, or the menu can't show on top
5. Open the `overlay` folder and double click `Start Cherry Grade.bat`. If Windows shows a warning, press **More info**, then **Run anyway**
6. Start Dirt Town and get in the excavator
7. Press **P** to open the menu. Click **-** and **+** to set your grade, then **X** to close it
8. Turn on the game's **Hold grade** button and dig

Run the `.bat` each time you play. It closes by itself when the game does.

### Set a slope or a drain

- Put the bucket edge on the ground where it starts, and face the cab the way it runs
- Click **+** on **Set level / aim here**
- Pick one on **Slope type**: falls, ramps, batters, V drains or flat drains
- For a drain, set **Depth**, **Drain sides**, **Drain bottom** and **Slope ahead**

### Nothing shows up?

- The menu only shows while you sit in the excavator
- Close the game and start it again, so it loads the newest version of the mod
- Look in Settings > Controls for **GRADE: open / close menu**, in case P is used for something else
- No mouse while the menu is open? Close the menu and open it again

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
