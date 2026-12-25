# Shuffle the 5k set as the desktop background.
#
#   just shuffle       a new picture every 30 minutes
#   just shuffle 10    ...or every 10
#   just undo          stop, and put back the background from before
#   just off           stop, and keep the current picture (macOS)
#
# Windows and Linux (GNOME, KDE Plasma) get the system's own slideshow, pointed
# at 5k/jpeg. macOS has no scriptable shuffle, so there `shuffle` installs a
# launchd agent that runs `just next` on a timer.
#
# Every recipe says what it is about to change before it changes it. The
# background from before the first change is saved, and kept until `just undo`.

set windows-shell := ["powershell.exe", "-NoLogo", "-NoProfile", "-Command"]

pictures := justfile_directory() / "5k"
agent := "local.backgrounds.shuffle"

_default:
    @just --list

# ---------------------------------------------------------------- macOS

# Change the background every so many minutes, starting now.
[macos]
shuffle minutes="30":
    #!/bin/sh
    set -eu
    service="gui/$(id -u)/{{ agent }}"
    plist="$HOME/Library/LaunchAgents/{{ agent }}.plist"
    cat <<NOTICE
    This installs a launchd agent, {{ agent }}, that sets a new
    background from 5k/heic every {{ minutes }} min, starting now and again at each login.
    It is written to $plist
    The background you have now is saved first.
      just off    stops it and keeps the current picture
      just undo   stops it and puts the saved background back
    macOS may show a "Background Items Added" notification for just.
    NOTICE
    launchctl bootout "$service" 2>/dev/null || true
    while launchctl print "$service" >/dev/null 2>&1; do sleep 0.2; done
    mkdir -p "$HOME/Library/LaunchAgents"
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
            <string>next</string>
        </array>
        <key>StartInterval</key><integer>$(( {{ minutes }} * 60 ))</integer>
        <key>RunAtLoad</key><true/>
    </dict>
    </plist>
    EOF
    launchctl bootstrap "gui/$(id -u)" "$plist"

# Switch every screen to another picture from the set.
[macos]
next:
    #!/usr/bin/osascript -lJavaScript
    function run() {
        ObjC.import('AppKit')
        const dir = '{{ pictures }}/heic'
        const saved = $.NSHomeDirectory().js + '/Library/Application Support/{{ agent }}/before.json'
        const files = $.NSFileManager.defaultManager
        const workspace = $.NSWorkspace.sharedWorkspace
        const screens = $.NSScreen.screens
        const names = ObjC.deepUnwrap(files.contentsOfDirectoryAtPathError(dir, null))
            .filter(file => file.endsWith('.heic'))
        const text = $.NSString.stringWithContentsOfFileEncodingError(saved, $.NSUTF8StringEncoding, null)
        const before = text.isNil() ? {} : JSON.parse(text.js)
        for (let i = 0; i < screens.count; i++) {
            const screen = screens.objectAtIndex(i)
            const name = screen.localizedName.js
            const current = workspace.desktopImageURLForScreen(screen)
            // What a screen showed before its first change is kept for `just undo`.
            if (!current.isNil() && !(name in before)) {
                before[name] = current.path.js
                files.createDirectoryAtPathWithIntermediateDirectoriesAttributesError(
                    $(saved).stringByDeletingLastPathComponent, true, $(), null)
                $(JSON.stringify(before)).writeToFileAtomicallyEncodingError(saved, true, $.NSUTF8StringEncoding, null)
            }
            const others = names.filter(file => current.isNil() || file !== current.lastPathComponent.js)
            const pool = others.length ? others : names
            const pick = pool[Math.floor(Math.random() * pool.length)]
            console.log('Setting the background on ' + name + ' to ' + pick)
            const done = workspace.setDesktopImageURLForScreenOptionsError(
                $.NSURL.fileURLWithPath(dir + '/' + pick), screen, workspace.desktopImageOptionsForScreen(screen), null)
            if (!done) throw new Error('macOS refused ' + pick)
        }
    }

# Stop changing the background. The current picture stays.
[macos]
off:
    @echo "Removing the launchd agent {{ agent }}. The background stays on its current picture."
    @launchctl bootout "gui/$(id -u)/{{ agent }}" 2>/dev/null || true
    @rm -f "$HOME/Library/LaunchAgents/{{ agent }}.plist"

# Stop, and put back the background from before the shuffle.
[macos]
undo: && _restore
    @echo "Removing the launchd agent {{ agent }} and putting back the background from before the shuffle."
    @launchctl bootout "gui/$(id -u)/{{ agent }}" 2>/dev/null || true
    @rm -f "$HOME/Library/LaunchAgents/{{ agent }}.plist"

# macOS only reports a picture file, so an aerial or other moving wallpaper
# does not come back as it was.
[macos]
_restore:
    #!/usr/bin/osascript -lJavaScript
    function run() {
        ObjC.import('AppKit')
        const saved = $.NSHomeDirectory().js + '/Library/Application Support/{{ agent }}/before.json'
        const files = $.NSFileManager.defaultManager
        const workspace = $.NSWorkspace.sharedWorkspace
        const screens = $.NSScreen.screens
        const text = $.NSString.stringWithContentsOfFileEncodingError(saved, $.NSUTF8StringEncoding, null)
        if (text.isNil()) {
            console.log('Nothing to put back: no background was saved.')
            return
        }
        const before = JSON.parse(text.js)
        for (let i = 0; i < screens.count; i++) {
            const screen = screens.objectAtIndex(i)
            const name = screen.localizedName.js
            if (!(name in before)) continue
            console.log('Setting the background on ' + name + ' back to ' + before[name])
            const done = workspace.setDesktopImageURLForScreenOptionsError(
                $.NSURL.fileURLWithPath(before[name]), screen, workspace.desktopImageOptionsForScreen(screen), null)
            if (!done) console.log('  macOS refused it: that file has probably been moved or deleted.')
            delete before[name]
        }
        const waiting = Object.keys(before)
        if (waiting.length) {
            $(JSON.stringify(before)).writeToFileAtomicallyEncodingError(saved, true, $.NSUTF8StringEncoding, null)
            console.log('Not attached now, so still saved: ' + waiting.join(', ') + '. Run just undo again when attached.')
        } else {
            files.removeItemAtPathError($(saved).stringByDeletingLastPathComponent, null)
        }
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
