# Airfields in color infrared

Seven aerial photographs of American airfields on color-infrared film, most of
them from 1972, cropped and sized as desktop backgrounds. On this film
vegetation shows red, water goes dark, and pavement goes blue-white.

| File | Airfield |
|---|---|
| `baltimore-bwi` | Baltimore/Washington International, called Friendship International until 1973 |
| `boston-logan` | Boston Logan |
| `chicago-ohare` | Chicago O'Hare |
| `denver-stapleton` | Denver Stapleton, closed in 1995 |
| `san-francisco-crissy-field` | Crissy Field and the Presidio, San Francisco |
| `seattle-tacoma` | Seattle-Tacoma |
| `washington-national` | Washington National |

Every picture is 5120×2880, which fits a 5K display exactly and has the same
shape as a 4K screen. `5k/heic` is for macOS; `5k/jpeg` is for Windows, Linux
and TVs. O'Hare, Washington National and Seattle-Tacoma are enlarged from
smaller scans, so they are softer than the others at 5K.

## Shuffle them as your background

With [just](https://github.com/casey/just) installed:

    just shuffle       # a new picture every 30 minutes
    just shuffle 10    # ...or every 10
    just undo          # stop, and put back the background from before
    just off           # stop, and keep the current picture (macOS)
    just next          # switch to another picture now (macOS)

Every recipe says what it is about to change before it changes it.

- **macOS:** tested. `shuffle` installs a launchd agent that stays running,
  which `off` and `undo` remove. macOS only lets a program change the desktop
  that is in view, so that one changes at once and each other desktop changes
  when you switch to it. `undo` puts the saved background back on the desktop
  in view only.
- **Linux:** GNOME and KDE Plasma, using the desktop's own slideshow. Not yet
  run on a real desktop.
- **Windows:** uses Windows' own slideshow. Not yet run.

## Source

Aerial photographs courtesy of the U.S. Geological Survey, downloaded from
[EarthExplorer](https://earthexplorer.usgs.gov). USGS describes the data it
creates as public domain and asks for that credit; see its
[data citation page](https://www.usgs.gov/centers/eros/data-citation).

The original scans are not in this repository: three of them are over GitHub's
limit for a single file.
