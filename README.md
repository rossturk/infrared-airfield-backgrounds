# Airfields in color infrared

Twenty-nine aerial photographs of American airfields on color-infrared film,
most of them from 1972, cropped and sized as desktop backgrounds. On this film
vegetation shows red, water goes dark, and pavement goes blue-white.

| File | Airfield | Photographed | USGS entity ID |
|---|---|---|---|
| `alameda-naval-air-station` | Naval Air Station Alameda, with the Bay Bridge and the San Francisco waterfront | 1972-05-22 | `AR6202001100077` |
| `baltimore-bwi` | Baltimore/Washington International, called Friendship International until 1973 | | |
| `biloxi-keesler-afb` | Keesler Air Force Base and the Biloxi peninsula, Mississippi | 1972-10-01 | `AR6215004100066` |
| `boston-logan` | Boston Logan | | |
| `chicago-ohare` | Chicago O'Hare | | |
| `concord-buchanan-field` | Buchanan Field, Concord, California | 1972-12-13 | `AR5720008550131` |
| `denver-stapleton` | Denver Stapleton, closed in 1995 | | |
| `everett-paine-field` | Paine Field, Everett, Washington | 1972-09-04 | `AR6212002900123` |
| `fort-leavenworth-sherman-field` | Sherman Army Airfield, Fort Leavenworth, Kansas, beside the Missouri River | 1972-09-10 | `AR6213001800209` |
| `galveston-scholes-field` | Scholes Field, Galveston, Texas | 1972-11-07 | `AR6220000300010` |
| `glenview-naval-air-station` | Naval Air Station Glenview, Illinois, closed in 1995 | 1972-06-04 | `AR6205002200007` |
| `half-moon-bay` | Half Moon Bay, California | 1972-11-18 | `AR6224002500221` |
| `huron-south-dakota` | Huron Regional Airport and the town of Huron, South Dakota | 1972-06-12 | `AR6205004800118` |
| `marietta-dobbins-lockheed` | Dobbins Air Force Base and the Lockheed plant, Marietta, Georgia | 1972-06-01 | `AR6205001100027` |
| `mesa-williams-afb` | Williams Air Force Base, Arizona, now Phoenix-Mesa Gateway | 1972-09-07 | `AR6212003900045` |
| `milwaukee-mitchell` | General Mitchell Field, Milwaukee | 1972-09-22 | `AR6211005600191` |
| `mountain-view-moffett-field` | Moffett Field, California | 1972-11-22 | `AR5720007130032` |
| `nenana-alaska` | Nenana Municipal Airport, Alaska, where the Nenana River meets the Tanana | 1972-07-26 | `AR6209004700069` |
| `new-orleans-naval-air-station` | Naval Air Station New Orleans, Belle Chasse | 1972-05-18 | `AR6201001500059` |
| `novato-hamilton-afb` | Hamilton Air Force Base, Novato, California | 1972-05-22 | `AR6202001300017` |
| `omaha-eppley-airfield` | Eppley Airfield, Omaha, between the Missouri River and Carter Lake | 1972-09-15 | `AR6213005000163` |
| `san-francisco-crissy-field` | Crissy Field and the Presidio, San Francisco | | |
| `san-francisco-international` | San Francisco International | 1972-11-22 | `AR5720007130008` |
| `seattle-sand-point` | Naval Air Station Seattle at Sand Point, on Lake Washington; the Navy stopped flying there in 1970 | 1972-09-04 | `AR6212002900128` |
| `seattle-tacoma` | Seattle-Tacoma | | |
| `wallops-flight-facility` | NASA Wallops, Virginia | 1972-08-22 | `AR5720006423699` |
| `washington-dulles` | Washington Dulles | 1972-12-02 | `AR5720008436664` |
| `washington-national` | Washington National | | |
| `ypsilanti-willow-run` | Willow Run, Ypsilanti, Michigan | 1972-06-11 | `AR6205004300270` |

Every picture is 5120×2880, which fits a 5K display exactly and has the same
shape as a 4K screen. `5k/heic` is for macOS; `5k/jpeg` is for Windows, Linux
and TVs. O'Hare, Seattle-Tacoma and Washington National are enlarged from
smaller scans, so they are softer than the others at 5K, Washington National
most of all.

Every picture is turned so that north is at the top. North was measured from
each field's runways against their published true headings, or from a street
grid or bridge where the runways are gone, and is within about half a degree.
Sand Point is the exception: the photograph itself is slightly skewed, so its
streets sit about one degree off on either side.

The twenty-two with a date are cut from USGS's high-resolution scans, with the
film border and the camera's data strip trimmed off. Three of them are
double-width frames joined from two overlapping scans (San Francisco
International, Moffett Field and Buchanan Field). On nine, the camera's grid
of fine registration crosses has been painted out (Baltimore, Denver,
Galveston, Dobbins, Glenview, Huron, Milwaukee, New Orleans and Willow Run).
One red blemish on the Glenview film is covered with the ground beside it.

The scans vary a great deal in brightness, contrast and colorfulness, so every
picture has been moved part of the way toward the middle of the set on those
three measures. Hues are left as scanned: the film and its age give some frames
a violet or blue cast. A slight vignette darkens the corners.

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
- **Windows:** uses Windows' own slideshow. Tested on Windows 11 ARM64
  (Snapdragon X Elite, Surface Laptop 7) with PowerShell 5.1.

## Source

Aerial photographs courtesy of the U.S. Geological Survey, downloaded from
[EarthExplorer](https://earthexplorer.usgs.gov). USGS describes the data it
creates as public domain and asks for that credit; see its
[data citation page](https://www.usgs.gov/centers/eros/data-citation).

The dated frames were flown by NASA aircraft in 1972. Each can be found in
EarthExplorer's Aerial Photo Single Frames collection by the entity ID in the
table above; downloading the full scan needs a free USGS account.

The original scans are not in this repository: most of them are over GitHub's
limit for a single file.
