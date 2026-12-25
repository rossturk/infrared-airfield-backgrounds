# Shuffle the 5k set as the desktop background.
#
#   just shuffle       a new picture every 30 minutes
#   just shuffle 10    ...or every 10
#   just undo          stop, and put back the background from before
#   just off           stop, and keep the current pictures (macOS)
#   just next          switch to another picture now (macOS)
#
# Windows and Linux (GNOME, KDE Plasma) get the system's own slideshow, pointed
# at 5k/jpeg. macOS has no scriptable shuffle, and only lets a program change
# the desktop that is in view. So there `shuffle` installs a launchd agent that
# stays running: it chooses a new picture on a timer, shows it at once on the
# desktop in view, and shows it on each other desktop as you switch to it.
#
# Every recipe says what it is about to change before it changes it. The
# background from before the first change is saved, and kept until `just undo`.

set windows-shell := ["powershell.exe", "-NoLogo", "-NoProfile", "-Command"]

pictures := justfile_directory() / "5k"
agent := "local.backgrounds.shuffle"

_default:
    @just --list

# ---------------------------------------------------------------- macOS

# Change the background on every desktop every so many minutes, starting now.
[macos]
shuffle minutes="30":
    #!/bin/sh
    set -eu
    case "{{ minutes }}" in
    ''|*[!0-9.]*) echo "Give the minutes as a number, such as: just shuffle 10" >&2; exit 1 ;;
    esac
    service="gui/$(id -u)/{{ agent }}"
    plist="$HOME/Library/LaunchAgents/{{ agent }}.plist"
    log="$HOME/Library/Logs/{{ agent }}.log"
    cat <<NOTICE
    This installs a launchd agent, {{ agent }}, that stays running in
    the background. Every {{ minutes }} min, starting now and again at each login, it chooses
    a new background from 5k/heic. The desktop in view changes at once, and each
    other desktop changes when you switch to it.
      agent  $plist
      log    $log
    The background you have now is saved first.
      just off    stops it and keeps the current pictures
      just undo   stops it and puts the saved background back
    macOS may show a "Background Items Added" notification for just.
    NOTICE
    launchctl bootout "$service" 2>/dev/null || true
    while launchctl print "$service" >/dev/null 2>&1; do sleep 0.2; done
    mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
    : > "$log"
    cat > "$plist" <<EOF
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0">
    <dict>
        <key>Label</key><string>{{ agent }}</string>
        <key>ProgramArguments</key>
        <array>
            <string>$(command -v just)</string>
            <string>--justfile</string>
            <string>{{ justfile() }}</string>
            <string>_mac</string>
            <string>watch</string>
            <string>{{ minutes }}</string>
        </array>
        <key>RunAtLoad</key><true/>
        <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
        <key>ThrottleInterval</key><integer>60</integer>
        <key>StandardErrorPath</key><string>$log</string>
    </dict>
    </plist>
    EOF
    launchctl bootstrap "gui/$(id -u)" "$plist"

# Switch to another picture now.
[macos]
next: && (_mac "next")
    @echo "Choosing another picture. The desktop in view changes now; while the shuffle is running, the others change as you switch to them."

# Stop changing the background. Every desktop keeps the picture it has.
[macos]
off: && _stop
    @echo "Removing the launchd agent {{ agent }}. Every desktop keeps the picture it has now."

# Stop, and put back the background from before the shuffle.
[macos]
undo: && _stop (_mac "restore")
    @echo "Removing the launchd agent {{ agent }} and putting the saved background back on the desktop in view."
    @echo "Other desktops keep the picture they have now: macOS only lets a program change the desktop in view."

[macos]
_stop:
    @launchctl bootout "gui/$(id -u)/{{ agent }}" 2>/dev/null || true
    @while launchctl print "gui/$(id -u)/{{ agent }}" >/dev/null 2>&1; do sleep 0.2; done
    @rm -f "$HOME/Library/LaunchAgents/{{ agent }}.plist" "$HOME/Library/Logs/{{ agent }}.log" "$HOME/Library/Application Support/{{ agent }}/now.json"

# The three things that touch the background: next, watch and restore.
#
# macOS only reports a picture file, so an aerial or other moving wallpaper
# does not come back as it was.
[macos]
_mac mode minutes="0":
    #!/usr/bin/osascript -lJavaScript
    ObjC.import('AppKit')

    const pictures = '{{ pictures }}/heic'
    const folder = $.NSHomeDirectory().js + '/Library/Application Support/{{ agent }}'
    const files = $.NSFileManager.defaultManager
    const workspace = $.NSWorkspace.sharedWorkspace
    let watching = false

    function load(name) {
        const text = $.NSString.stringWithContentsOfFileEncodingError(folder + '/' + name, $.NSUTF8StringEncoding, null)
        return text.isNil() ? {} : JSON.parse(text.js)
    }

    function save(name, value) {
        files.createDirectoryAtPathWithIntermediateDirectoriesAttributesError(folder, true, $(), null)
        $(JSON.stringify(value)).writeToFileAtomicallyEncodingError(folder + '/' + name, true, $.NSUTF8StringEncoding, null)
    }

    // The log of the agent gets the time on each line.
    function say(text) {
        console.log(watching ? new Date().toLocaleString() + '  ' + text : text)
    }

    // Every attached screen, with the picture on the desktop it has in view.
    function screens() {
        const attached = $.NSScreen.screens
        const list = []
        for (let i = 0; i < attached.count; i++) {
            const screen = attached.objectAtIndex(i)
            const url = workspace.desktopImageURLForScreen(screen)
            list.push({ screen, name: screen.localizedName.js, showing: url.isNil() ? null : url.path.js })
        }
        return list
    }

    function show(screen, picture) {
        return workspace.setDesktopImageURLForScreenOptionsError(
            $.NSURL.fileURLWithPath(picture), screen, workspace.desktopImageOptionsForScreen(screen), null)
    }

    function same(one, other) {
        const real = path => $(path).stringByResolvingSymlinksInPath.js
        return Boolean(one && other) && real(one) === real(other)
    }

    // Choose another picture for each screen, then show it.
    function choose() {
        const names = (ObjC.deepUnwrap(files.contentsOfDirectoryAtPathError(pictures, null)) || [])
            .filter(file => file.endsWith('.heic'))
        if (!names.length) throw new Error('No pictures in ' + pictures)
        const chosen = load('now.json')
        const before = load('before.json')
        for (const { name, showing } of screens()) {
            // What a screen showed before its first change is kept for `just undo`.
            if (showing && !(name in before)) {
                before[name] = showing
                save('before.json', before)
            }
            const last = [chosen[name], showing].map(path => path && path.split('/').pop())
            const others = names.filter(file => !last.includes(file))
            const pool = others.length ? others : names
            chosen[name] = pictures + '/' + pool[Math.floor(Math.random() * pool.length)]
        }
        save('now.json', chosen)
        catchUp()
    }

    // Show the chosen picture on each desktop in view that does not show it yet.
    // macOS only lets a program change the desktop that is in view, so the agent
    // calls this again whenever another desktop comes into view.
    function catchUp() {
        const chosen = load('now.json')
        for (const { screen, name, showing } of screens()) {
            const picture = chosen[name]
            if (!picture || same(picture, showing)) continue
            say('Setting the background on ' + name + ' to ' + picture.split('/').pop())
            if (!show(screen, picture)) say('  macOS refused it.')
        }
    }

    function restore() {
        const before = load('before.json')
        if (!Object.keys(before).length) say('Nothing to put back: no background was saved.')
        for (const { screen, name } of screens()) {
            if (!(name in before)) continue
            say('Setting the background on ' + name + ' back to ' + before[name])
            if (!show(screen, before[name])) say('  macOS refused it: that file has probably been moved or deleted.')
            delete before[name]
        }
        const waiting = Object.keys(before)
        if (waiting.length) {
            save('before.json', before)
            say('Not attached now, so still saved: ' + waiting.join(', ') + '. Run just undo again when attached.')
        } else {
            files.removeItemAtPathError(folder, null)
        }
    }

    // Stay running: choose on a timer, and catch each desktop up as it comes into view.
    function watch(minutes) {
        if (!(minutes > 0)) throw new Error('Give the minutes as a number above zero.')
        watching = true
        const attempt = work => () => {
            try { work() } catch (error) { say(String(error)) }
        }
        const after = (seconds, action, repeats) =>
            $.NSTimer.scheduledTimerWithTimeIntervalTargetSelectorUserInfoRepeats(seconds, agent, action, $(), repeats)
        ObjC.registerSubclass({
            name: 'BackgroundShuffle',
            methods: {
                'timer:': { types: ['void', ['id']], implementation: attempt(choose) },
                'settled:': { types: ['void', ['id']], implementation: attempt(catchUp) },
                'arrived:': {
                    types: ['void', ['id']],
                    implementation: attempt(() => {
                        catchUp()
                        // For a moment macOS can still report the picture of the desktop just left.
                        after(1, 'settled:', false)
                    }),
                },
            },
        })
        const agent = $.BackgroundShuffle.alloc.init
        workspace.notificationCenter.addObserverSelectorNameObject(
            agent, 'arrived:', 'NSWorkspaceActiveSpaceDidChangeNotification', $())
        after(minutes * 60, 'timer:', true)
        attempt(choose)()
        $.NSRunLoop.currentRunLoop.run
    }

    function run() {
        const mode = '{{ mode }}'
        if (mode === 'next') choose()
        else if (mode === 'restore') restore()
        else if (mode === 'watch') watch(Number('{{ minutes }}'))
        else throw new Error('Unknown mode: ' + mode)
    }

# ---------------------------------------------------------------- Linux

# Change the background every so many minutes (GNOME or KDE Plasma).
[linux]
shuffle minutes="30":
    #!/bin/sh
    set -eu
    dir="{{ pictures }}/jpeg"
    seconds=$(( {{ minutes }} * 60 ))
    case "${XDG_CURRENT_DESKTOP:-}" in
    *KDE*)
        echo "Setting Plasma's wallpaper on every desktop to a shuffled slideshow of $dir, changing every {{ minutes }} min."
        echo "The wallpaper you have now is saved first. To get it back: just undo"
        dbus-send --session --print-reply --dest=org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "string:
            for (const desktop of desktops()) {
                const group = ['Wallpaper', 'org.kde.slideshow', 'General'];
                const plugin = desktop.wallpaperPlugin;
                desktop.currentConfigGroup = group;
                if (!desktop.readConfig('ShuffleUndoPlugin')) {
                    desktop.writeConfig('ShuffleUndoPlugin', plugin);
                    for (const key of ['SlidePaths', 'SlideInterval', 'SlideshowMode']) {
                        desktop.writeConfig('ShuffleUndo' + key, desktop.readConfig(key));
                    }
                }
                desktop.wallpaperPlugin = 'org.kde.slideshow';
                desktop.currentConfigGroup = group;
                desktop.writeConfig('SlidePaths', ['$dir']);
                desktop.writeConfig('SlideInterval', $seconds);
                desktop.writeConfig('SlideshowMode', 0);
            }" >/dev/null
        ;;
    *GNOME*|*Unity*|*Budgie*)
        # GNOME plays a fixed list, so the order is shuffled here, once per run.
        xml="${XDG_DATA_HOME:-$HOME/.local/share}/backgrounds-shuffle.xml"
        before="${XDG_STATE_HOME:-$HOME/.local/state}/backgrounds-shuffle/before"
        echo "Writing a slideshow list to $xml and setting it as the GNOME background: the pictures in $dir, changing every {{ minutes }} min."
        echo "The background you have now is saved first. To get it back: just undo"
        if [ ! -f "$before" ]; then
            mkdir -p "$(dirname "$before")"
            for key in picture-uri picture-uri-dark picture-options; do
                value=$(gsettings get org.gnome.desktop.background "$key" 2>/dev/null) && echo "$key $value" || true
            done > "$before"
        fi
        mkdir -p "$(dirname "$xml")"
        find "$dir" -name '*.jpg' | shuf | awk -v seconds="$seconds" '
            { file[NR] = $0 }
            END {
                print "<background>"
                print "  <starttime><year>2020</year><month>1</month><day>1</day><hour>0</hour><minute>0</minute><second>0</second></starttime>"
                for (i = 1; i <= NR; i++) {
                    printf "  <static><duration>%d.0</duration><file>%s</file></static>\n", seconds - 2, file[i]
                    printf "  <transition type=\"overlay\"><duration>2.0</duration><from>%s</from><to>%s</to></transition>\n", file[i], file[i % NR + 1]
                }
                print "</background>"
            }' > "$xml"
        gsettings set org.gnome.desktop.background picture-uri "file://$xml"
        gsettings set org.gnome.desktop.background picture-uri-dark "file://$xml" 2>/dev/null || true
        gsettings set org.gnome.desktop.background picture-options zoom
        ;;
    *)
        echo "No recipe for this desktop (${XDG_CURRENT_DESKTOP:-unknown}). The pictures are in $dir" >&2
        exit 1
        ;;
    esac

# Stop, and put back the background from before the shuffle.
[linux]
undo:
    #!/bin/sh
    set -eu
    case "${XDG_CURRENT_DESKTOP:-}" in
    *KDE*)
        echo "Setting Plasma's wallpaper on every desktop back to what it was before the shuffle."
        dbus-send --session --print-reply --dest=org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "string:
            for (const desktop of desktops()) {
                desktop.currentConfigGroup = ['Wallpaper', 'org.kde.slideshow', 'General'];
                const plugin = desktop.readConfig('ShuffleUndoPlugin');
                if (!plugin) continue;
                if (plugin == 'org.kde.slideshow') {
                    for (const key of ['SlidePaths', 'SlideInterval', 'SlideshowMode']) {
                        desktop.writeConfig(key, desktop.readConfig('ShuffleUndo' + key));
                    }
                }
                desktop.writeConfig('ShuffleUndoPlugin', '');
                desktop.wallpaperPlugin = plugin;
            }" >/dev/null
        ;;
    *GNOME*|*Unity*|*Budgie*)
        before="${XDG_STATE_HOME:-$HOME/.local/state}/backgrounds-shuffle/before"
        if [ ! -f "$before" ]; then
            echo "Nothing to put back: no background was saved."
            exit 0
        fi
        echo "Setting the GNOME background back to what it was before the shuffle."
        while read -r key value; do
            gsettings set org.gnome.desktop.background "$key" "$value"
        done < "$before"
        rm -f "$before" "${XDG_DATA_HOME:-$HOME/.local/share}/backgrounds-shuffle.xml"
        ;;
    *)
        echo "No recipe for this desktop (${XDG_CURRENT_DESKTOP:-unknown})." >&2
        exit 1
        ;;
    esac

# Say how to stop the slideshow.
[linux]
off:
    @echo "This is the desktop's own slideshow. Run: just undo  (or pick another background in its settings)."

# ---------------------------------------------------------------- Windows

# Change the background every so many minutes.
[windows]
shuffle minutes="30":
    @$action = 'shuffle'; $minutes = {{ minutes }}; Invoke-Expression $env:WINDOWS_SLIDESHOW

# Stop, and put back the background from before the shuffle.
[windows]
undo:
    @$action = 'undo'; Invoke-Expression $env:WINDOWS_SLIDESHOW

# Say how to stop the slideshow.
[windows]
off:
    @Write-Host "This is Windows' own slideshow. Run: just undo  (or pick another background in Settings > Personalization)."

# Windows has no command for this, only the IDesktopWallpaper COM interface.
# It travels as an environment variable so that PowerShell runs it as a command:
# a script file would be refused under the default execution policy.
#
# A slideshow that was already running before the shuffle comes back as the
# pictures it was showing, not as a slideshow.
export WINDOWS_SLIDESHOW := '''
$ErrorActionPreference = 'Stop'
$saved = Join-Path $env:LOCALAPPDATA 'backgrounds-shuffle\before.txt'
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

// The methods not called here are placeholders: they keep the ones that are
// called in their places in the interface's method table.
[ComImport, Guid("B92B56A9-8B55-4E14-9A89-0199BBB6F93B"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IDesktopWallpaper {
    void SetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string monitor, [MarshalAs(UnmanagedType.LPWStr)] string picture);
    [return: MarshalAs(UnmanagedType.LPWStr)] string GetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string monitor);
    [return: MarshalAs(UnmanagedType.LPWStr)] string GetMonitorDevicePathAt(uint index);
    uint GetMonitorDevicePathCount();
    void GetMonitorRECT();
    void SetBackgroundColor();
    void GetBackgroundColor();
    void SetPosition(int position);
    int GetPosition();
    void SetSlideshow(IntPtr items);
    void GetSlideshow();
    void SetSlideshowOptions(int options, uint tickMilliseconds);
}

[ComImport, Guid("C2CF3110-460E-4FC1-B9D0-8A1C0C9CC4BD")]
class DesktopWallpaper {}

public static class Slideshow {
    [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
    static extern void SHCreateItemFromParsingName(string path, IntPtr bindContext, ref Guid interfaceId, out IntPtr item);

    [DllImport("shell32.dll", PreserveSig = false)]
    static extern void SHCreateShellItemArrayFromShellItem(IntPtr item, ref Guid interfaceId, out IntPtr items);

    public static void Shuffle(string folder, uint tickMilliseconds) {
        Guid shellItem = new Guid("43826D1E-E718-42EE-BC55-A1E261C37BFE");
        Guid shellItemArray = new Guid("B63EA76D-1F85-456F-A19C-48159EFA858B");
        IntPtr item, items;
        SHCreateItemFromParsingName(folder, IntPtr.Zero, ref shellItem, out item);
        SHCreateShellItemArrayFromShellItem(item, ref shellItemArray, out items);
        IDesktopWallpaper desktop = (IDesktopWallpaper) new DesktopWallpaper();
        desktop.SetPosition(4);                            // 4 = fill
        desktop.SetSlideshow(items);
        desktop.SetSlideshowOptions(1, tickMilliseconds);  // 1 = shuffle
    }

    // The picture position, then one line per monitor: its id, a tab, its picture.
    public static string[] Snapshot() {
        IDesktopWallpaper desktop = (IDesktopWallpaper) new DesktopWallpaper();
        List<string> lines = new List<string>();
        lines.Add(desktop.GetPosition().ToString());
        uint monitors = desktop.GetMonitorDevicePathCount();
        for (uint i = 0; i < monitors; i++) {
            try {
                string monitor = desktop.GetMonitorDevicePathAt(i);
                string picture = desktop.GetWallpaper(monitor);
                if (!String.IsNullOrEmpty(picture)) lines.Add(monitor + "\t" + picture);
            } catch (Exception) {}  // a monitor Windows remembers but that is not attached
        }
        return lines.ToArray();
    }

    public static void Restore(string[] lines) {
        IDesktopWallpaper desktop = (IDesktopWallpaper) new DesktopWallpaper();
        for (int i = 1; i < lines.Length; i++) {
            string[] parts = lines[i].Split('\t');
            try { desktop.SetWallpaper(parts[0], parts[1]); } catch (Exception) {}
        }
        desktop.SetPosition(Int32.Parse(lines[0]));
    }
}
'@
if ($action -eq 'shuffle') {
    $folder = (Resolve-Path '5k\jpeg').Path
    Write-Host "Setting the Windows desktop background to a shuffled slideshow of $folder, changing every $minutes min."
    Write-Host "The background you have now is saved first. To get it back: just undo"
    if (-not (Test-Path $saved)) {
        New-Item -ItemType Directory -Force (Split-Path $saved) | Out-Null
        [Slideshow]::Snapshot() | Set-Content $saved -Encoding UTF8
    }
    [Slideshow]::Shuffle($folder, [uint32]$minutes * 60000)
} elseif (Test-Path $saved) {
    Write-Host "Setting the Windows desktop background back to what it was before the shuffle."
    [Slideshow]::Restore(@(Get-Content $saved -Encoding UTF8))
    Remove-Item $saved
} else {
    Write-Host "Nothing to put back: no background was saved."
}
'''
