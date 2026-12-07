# Key display

A bar widget for the Omarchy desktop that shows the keys you are pressing — and,
because a key on Omarchy is usually a shortcut, what that shortcut is bound to
here. Built for demos, screen recordings, teaching and for learning the desktop's
own keymap.

![The chip in the bar after pressing Super + I](preview.png)

Press `Super + I` and the chip reads **切换输入语言** (or "toggle input language"
on an English system); press `Super + Enter` and it reads **终端**. Combinations
Omarchy has no binding for fall back to the keys themselves, `Super + Shift + S`.
Left-click the chip for a keycap card with the last few pressings, each with its
bound action underneath.

## Install

Requires Omarchy 4.5 / 4.6+ (Quickshell shell, Hyprland 0.57+ with the Lua config).

```sh
omarchy plugin add https://github.com/X15964623340/omarchy-key-display.git --enable
```

That only installs the widget. The keystrokes themselves come from a small hook
in the Hyprland config, which the plugin cannot add by itself — run the bundled
script once:

```sh
~/.config/omarchy/plugins/zhong.keys/install.sh
```

It appends one line to `~/.config/hypr/hyprland.lua` (idempotent, and it prints
what it changed), then reloads Hyprland. The line is:

```lua
pcall(dofile, (os.getenv("HOME") or "") .. "/.config/omarchy/plugins/zhong.keys/keystrokes.lua")
```

Finally put the widget in the bar and restart the shell so the new QML is picked
up (plugin files reload hot, but a bar widget is only rebuilt when the shell
starts):

```sh
omarchy bar put zhong.keys --section right
omarchy-restart-shell
```

## Use it

- **Left-click** the chip: open or close the keycap card.
- **Right-click**: pause the display. The chip dims and nothing is written at
  all — useful before typing a password.
- **Middle-click**: clear the trail.
- Open card keeps the last 9 seconds of presses, closed chip keeps 2.4 seconds.

## How it works

Two halves, because Hyprland owns the keyboard and the shell owns the bar.

`keystrokes.lua` subscribes to `input.keyboard.key`, tracks held modifiers from
the event stream itself (no layout or XKB queries), and appends one line per
press — `keycode state MODS` — to `~/.cache/omarchy-keystrokes/events`. It writes
only while `~/.cache/omarchy-keystrokes/armed` exists, and truncates the file
past 8 KB. At config load it also caches Omarchy's localized shortcut list:

```sh
omarchy menu keybindings --print > ~/.cache/omarchy-keystrokes/binds.txt
```

`BarWidget.qml` watches both files with `FileView`, names each keycode with
`KeyLabels.js` (generated from xkbcommon, so the US layout names are right even
if the current layout is not), looks the combination up in the shortcut list,
and draws the chip with `WidgetButton` plus a `PopupCard` holding `KeyCard.qml`.

Shortcut matching is done on canonical tokens, so `SUPER SHIFT + RETURN → 浏览器`
and a press of Super, Shift and Return meet in the same place. Alternatives on
one line (`SUPER + W / SUPER + Q → 关闭窗口`) are indexed separately, and aliases
are folded: `Enter`/`Return`, `Esc`/`Escape`, `Del`/`Delete`, `PgUp`/`Page_Up`,
arrows, `Ins`, `PrtSc`.

### Keeping the shortcut list fresh

The list is a snapshot taken at Hyprland config load. After changing bindings
(or updating Omarchy), run:

```sh
hyprctl reload
```

which regenerates `binds.txt`; the widget picks it up live.

## Settings

Both live in the widget's entry in `~/.config/omarchy/shell.json`, or in
Omarchy's settings UI for the widget:

| Key | Meaning | Default |
| --- | --- | --- |
| `maxChips` | Keycaps kept in the card (1–10) | 5 |
| `barShowsFunction` | Name the bound action in the bar instead of the keys | true |

## Language

Descriptions come from Omarchy's own keybinding table, so they follow the desktop
language. The widget's own strings ship in English and Simplified Chinese
(`i18n/en.json`, `i18n/zh-CN.json`); any other Omarchy language falls back to
English until someone adds a file.

Keycap names are for a US layout: on another layout the right keys show, with US
labels.

## Privacy

Only keycodes and modifier names leave the keyboard, into a `0700` cache
directory, capped at 8 KB, and the widget keeps only the last few combinations.
Nothing is sent anywhere. Pausing (right-click) removes the marker, so the hook
stops writing entirely rather than filtering afterwards. Note that a pattern of
keycodes is still metadata — pause it when that matters.

## Remove

```sh
~/.config/omarchy/plugins/zhong.keys/uninstall.sh   # drops the Hyprland hook line
omarchy plugin remove zhong.keys --yes
rm -rf ~/.cache/omarchy-keystrokes
```

## Files

| File | Role |
| --- | --- |
| `manifest.json` | plugin manifest (`bar-widget`) |
| `BarWidget.qml` | the bar chip, file watchers, shortcut index |
| `KeyCard.qml` | the popup card |
| `KeyLabels.js` | keycode → key name table |
| `keystrokes.lua` | Hyprland hook that writes the event file |
| `install.sh` / `uninstall.sh` | add / remove the Hyprland config line |
| `i18n/` | widget strings |

## License

MIT — see [LICENSE](LICENSE).
