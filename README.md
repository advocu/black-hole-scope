# Black Hole Scope

Black Hole Scope is a small bar widget for [Omarchy](https://omarchy.org). It shows a small, icon-only black hole mark in the bar: a Gargantua-style lensing ring with a tilted accretion disc, drawn in your theme's colour. Click it to open a panel with four pages about black holes, all built from real, published catalog data.

![Black Hole Scope preview](preview.png)

## The four pages

1. **Closest**: a moving map of our Milky Way seen from above. The Sun is marked, Sagittarius A\* sits at the centre, and the confirmed black holes in our galaxy are drawn at their real positions. Below the map is a list ordered by distance from our Solar System, nearest first.
2. **Latest**: the most recently discovered black holes, newest first. This mixes ESA Gaia discoveries, other telescope finds, and confident black-hole mergers recorded by gravitational-wave detectors (GWOSC).
3. **Supermassives**: the nearest supermassive black holes, nearest first, each with its size shown as a small bar.
4. **Candidates**: 25 unconfirmed black hole candidates, nearest first. These are suspected black holes (mostly X-ray binaries) that are still waiting for their mass to be confirmed.

Pick a row with the mouse or with `j` / `k` to see its details: distance, mass, horizon size, and where the data comes from, written in plain English.

## Sorting the lists

Click any column heading (for example `NAME`, `DIST`, `MASS` or `HOST GALAXY`) to sort by that column. Click it again to reverse the order. A small arrow (`▲` or `▼`) shows which column is sorted and in which direction. Rows with a missing value always go to the bottom. Each page remembers its own sort while the panel is open.

## Moving around the Milky Way map (page 1)

- **Zoom**: scroll the mouse wheel over the map (it zooms toward the pointer), double-click the map, or press `+` / `-`.
- **Pan**: drag the map with the mouse, or use the arrow keys or `W` `A` `S` `D` once the map is zoomed or moved.
- **Focus**: press `f`, click the `Focus` pill, or double-click a row or a dot to centre the map on the selected black hole.
- **Sun**: click the `Sun` pill to centre the map on the Sun.
- **Reset**: press `0` or click the `Reset` pill to go back to the full Milky Way view.

## Glossary

Press `?` or click the `?` button in the top-right corner to open a short glossary of the units and terms used in the panel (`M☉`, `ly` / `Mly`, `AU`, horizon, dormant, X-ray binary, merger, candidate). Press `?` or Esc, or click `Close`, to close it.

## Keyboard and mouse

| Key / action | What it does |
|---|---|
| `1` `2` `3` `4` or click a tab | Switch between Closest, Latest, Supermassives and Candidates |
| `j` / `k` | Select the next / previous black hole |
| Down / Up | Select the next / previous black hole (on page 1, when the map is zoomed or moved, they pan the map instead) |
| Left / Right or `A` `D` `W` `S` | Pan the map on page 1 when it is zoomed or moved |
| Click a row or a dot on the map | Select that black hole |
| Click a column heading | Sort by that column (click again to reverse) |
| Mouse wheel, double-click the map, `+` / `-` | Zoom the Milky Way map (page 1) |
| Drag the map | Pan the map (page 1) |
| `f`, `Focus` pill, or double-click a row or dot | Centre the map on the selected black hole |
| `Sun` pill | Centre the map on the Sun |
| `0` or `Reset` pill | Reset the map to the full Milky Way view |
| `g` or the HOLO button | Switch between plain and hologram look |
| Space | Show / hide names on the map |
| `?` | Open / close the glossary |
| Esc | Close the glossary if it is open; otherwise close the panel |

The panel always opens on page 1 with the glossary closed. The map turns slowly only while the panel is open, and stops by itself 20 seconds after opening or after your last action.

## Settings

Change these in Omarchy's bar widget settings:

| Setting | Default | Meaning |
|---|---|---|
| `showNames` | on | Show black hole names on the Milky Way map |
| `hologram` | off | Start in hologram mode |

Space and `g` change the same settings and remember your choice.

## Control from a terminal

```
omarchy-shell blackholescope open|close|toggle
omarchy-shell blackholescope setPage 1|2|3|4
omarchy-shell blackholescope select <id>
omarchy-shell blackholescope setHolo true|false
omarchy-shell blackholescope setNames true|false
omarchy-shell blackholescope refresh
omarchy-shell blackholescope status
```

`setPage` opens the panel if it is closed. `refresh` does not download anything; it only reports the bundled snapshot, because this version is offline-only.

## Units

- **Distances** are measured from our Solar System and always shown in light-years (`ly`), or millions of light-years (`Mly`) once a distance reaches 1,000,000 ly.
- **Size** (`Horizon`) means the diameter of the event horizon (the "point of no return" around a black hole). It is worked out from the black hole's mass as if the black hole were **not spinning** (the Schwarzschild horizon): about 5.9 km of diameter for each solar mass. Real spinning black holes can have slightly different horizons. Sizes are shown in `km`, `million km` or `AU` (1 AU is the Earth–Sun distance).
- A missing value is shown as `–`, never as 0.

## Data and offline use

All data is bundled with the plugin in `blackholes-data.js`. **This version works fully offline and never connects to the internet.** It runs no background programs and writes nothing except its own widget settings.

Sources include ESA Gaia DR4, the BlackCAT catalogue of X-ray binary black holes, ESA Gaia DR3 and published parallaxes, microlensing papers, the Gravitational Wave Open Science Center (GWOSC), and published supermassive black hole masses and distances (including GRAVITY and Event Horizon Telescope results). Every number is traced to its source in [DATA-CREDITS.md](DATA-CREDITS.md).

## Install

```sh
omarchy plugin add https://github.com/advocu/black-hole-scope --enable
```

The widget goes to the right side of the bar. Or copy this folder into `~/.config/omarchy/plugins/io.github.advocu.black-hole-scope` and enable **Black Hole Scope** in Omarchy's bar widget settings.

## Remove

```sh
omarchy plugin remove io.github.advocu.black-hole-scope
```

Or delete `~/.config/omarchy/plugins/io.github.advocu.black-hole-scope` and restart the Omarchy shell. The plugin writes no files of its own outside its Omarchy widget settings (`showNames`, `hologram`), so removing it leaves nothing behind.

## Dependencies and permissions

No external packages, no elevated privileges, no hooks, no background programs, and no network access. The plugin is 100% offline using its bundled `blackholes-data.js` snapshot and never modifies Hyprland or Omarchy shell configuration.

## License

MIT License. See [LICENSE](LICENSE). Official public astronomical catalog sources and citations are documented in [DATA-CREDITS.md](DATA-CREDITS.md).
