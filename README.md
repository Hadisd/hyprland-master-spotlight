# Master Spotlight

A custom Hyprland Lua layout that keeps one master window visible and gives the
focused secondary window the remaining space. Other secondary windows wait
off-screen until focused.

## Features

- Spotlight or normally stack secondary windows.
- Remember the last spotlighted secondary window.
- Swap any window with the master.
- Resize the master split with the keyboard or `SUPER + RMB`.
- Use `left`, `right`, `top`, or `bottom` master orientation.
- Keep separate state for each workspace.

## Requirements

- Hyprland with Lua configuration support.
- Tested with Hyprland 0.56.1.

## Installation

Copy `master-spotlight.lua` into your Hyprland modules directory:

```sh
cp master-spotlight.lua ~/.config/hypr/modules/master-spotlight.lua
```

Load and select the layout in `hyprland.lua`:

```lua
require("modules.master-spotlight")

hl.config({
    general = {
        layout = "lua:master_spotlight",
    },
    master = {
        mfact = 0.60,
        orientation = "right",
    },
})
```

Edit your keybindings file (for example, `modules/binds.lua`) and import
Spotlight there too. These bindings control Spotlight mode (`SUPER + C`),
master swapping (`SUPER + W`), and mouse resizing (`SUPER + RMB`):

```lua
local spotlight = require("modules.master-spotlight")

-- Toggle between Spotlight and a normal slave stack.
hl.bind("SUPER + C", hl.dsp.layout("toggle"))

-- Swap the focused window with the master.
hl.bind("SUPER + W", hl.dsp.layout("swapwithmaster"))

-- Resize using the keyboard.
hl.bind("SUPER + ALT + left",  hl.dsp.layout("mfact -0.05"), { repeating = true })
hl.bind("SUPER + ALT + right", hl.dsp.layout("mfact +0.05"), { repeating = true })

-- Resize using SUPER + right-drag.
hl.bind("SUPER + mouse:273", spotlight.begin_resize)
hl.bind("SUPER + mouse:273", spotlight.end_resize, { release = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })
```

The native resize binding is retained so floating windows continue to resize
normally.

If you are replacing `master_expand`, update every old reference:

- `require("modules.expand")` → `require("modules.master-spotlight")`
- `layout = "lua:master_expand"` → `layout = "lua:master_spotlight"`
- Make sure the `C`, `W`, and mouse bindings above use the Spotlight layout and
  `spotlight.begin_resize` / `spotlight.end_resize`.

## Layout messages

| Message | Effect |
| --- | --- |
| `toggle` | Toggle Spotlight mode |
| `expand` | Enable Spotlight mode |
| `restore` | Show the normal slave stack |
| `mfact +0.05` | Change the split ratio relatively |
| `mfact 0.60` | Set the split ratio directly |
| `swapwithmaster` | Swap the focused window with the master |

## Test

Run the dependency-free smoke test:

```sh
lua test.lua
```

## License

MIT
