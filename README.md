# Omarchy Character Picker

An emoji-style overlay for finding, inserting, and copying Unicode characters.
It follows the active Omarchy menu theme and works with the stock Omarchy shell.

![Character Picker showing Unicode arrow search results](preview.png)

## Install

From a running Omarchy session:

```bash
omarchy plugin add https://github.com/reggieaalbios/omarchy-character-picker --enable
```

If you already have a local plugin with the ID `nica.character-picker`, keep using
that installation or back it up and move it outside the plugins directory before
installing the Git-managed copy.

Open or close the picker directly with:

```bash
omarchy-shell shell toggle nica.character-picker
```

For **Super+Ctrl+U**, add this line to `~/.config/hypr/bindings.lua`. If you
already have a Character Picker shortcut on a different key, remove that binding
first. The line replaces any existing binding on **Super+Ctrl+U**. On a setup with
Caps Lock mapped to Super, press **Caps+Ctrl+U**.

```lua
o.rebind("SUPER + CTRL + U", "Character Picker", { panel = "nica.character-picker" })
```

Run `hyprctl reload` to apply the binding.

## Controls

| Input | Action |
| --- | --- |
| Type | Search by character, Unicode name, alias, or code point. Try `peso`, `box drawings`, `U+00F1`, or `0x2192`. |
| Arrow keys | Move between characters. |
| Page Up / Page Down | Move by a page. |
| Mouse | Hover to select, scroll to browse, and click to insert. |
| Enter | Close the picker and insert into the previously focused app. |
| Ctrl+Enter | Close the picker and put the character on the Wayland clipboard for manual paste. |
| Escape | Clear the query, then close the picker when the query is empty. Click outside the card to close it directly. |

Enter and clicks use Omarchy’s emoji insertion helper. It briefly takes
ownership of the clipboard and sends **Shift+Insert**. Insertion requires an app
that accepts that paste shortcut. The previous clipboard contents may be
replaced, depending on the clipboard manager. **Ctrl+Enter** explicitly replaces
the clipboard with the chosen character and leaves pasting to you.

## Catalog and recents

The offline catalog contains 4,843 individual characters from selected Unicode
blocks, including Latin and other letters, punctuation, currency signs,
arrows, math operators, box-drawing characters, and decorative symbols.
It covers a subset of Unicode’s Basic Multilingual Plane. Recent choices appear
before featured characters when the search is empty. The last 24 distinct
choices are stored in `${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/character-picker-recents.json`.

## Update or remove

```bash
omarchy plugin update nica.character-picker
omarchy plugin remove nica.character-picker
```

If you added the optional Hyprland binding, remove its line from
`~/.config/hypr/bindings.lua` and reload Hyprland when uninstalling.

## License and attribution

The plugin is released under the [MIT License](LICENSE). The overlay is adapted
from the stock emoji picker in [Omarchy](https://github.com/omacom/omarchy) and
uses its theme components and insertion command. The upstream MIT notice is in
[LICENSE-OMARCHY](LICENSE-OMARCHY).

The bundled catalog includes Unicode Character Database data. See
[NOTICE-UNICODE.md](NOTICE-UNICODE.md) and [LICENSE-UNICODE](LICENSE-UNICODE).
