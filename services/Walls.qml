pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.Models
import Caelestia.Scheme
import qs.utils

// The fork's additions on top of Caelestia.Scheme's Wallpapers: Wallpaper Engine entries,
// categories and the transition setting. Wallpapers stays the source of truth for the
// current wallpaper and its previews.
Searcher {
    id: root

    readonly property string wallpaperEngineDir: Quickshell.env("HOME") + "/.local/share/Steam/steamapps/workshop/content/431960"
    readonly property string wallpaperEngineCategory: "Wallpaper Engine"

    // Wallpaper and preview handling lives in Caelestia.Scheme
    readonly property string current: Wallpapers.current
    readonly property string currentCommitted: Wallpapers.currentCommitted

    property bool enableAnimation: true
    property alias weVolume: weAdapter.volume
    property alias weSilent: weAdapter.silent

    readonly property var grouped: {
        const groups = {
            Main: []
        };
        for (const w of root.list) {
            const category = getCategoryFor(w) || "Main";
            if (!groups[category])
                groups[category] = [];
            groups[category].push(w);
        }
        return groups;
    }
    readonly property var categories: ["Main", ...Object.keys(grouped).filter(c => c !== "Main").sort()]

    function isWallpaperEngine(path: string): bool {
        return path.startsWith(wallpaperEngineDir);
    }

    // Empty for wallpapers at the root of the wallpapers folder
    function getCategoryFor(w: FileSystemEntry): string {
        return isWallpaperEngine(w.path) ? wallpaperEngineCategory : Wallpapers.categoryFor(w);
    }

    // Wallpaper Engine entries are project.json files; their preview image stands in for them
    function getThumbnailPath(path: string): string {
        if (!path.endsWith("project.json"))
            return path;

        try {
            const preview = JSON.parse(CUtils.readFile(path)).preview;
            if (preview)
                return path.slice(0, -"project.json".length) + preview;
        } catch (e) {
            console.warn("Failed to parse project.json:", e);
        }
        return path;
    }

    function setWallpaper(path: string): void {
        if (path)
            Wallpapers.setWallpaper(getThumbnailPath(path));
    }

    function preview(path: string): void {
        if (path)
            Wallpapers.setWallpaper(getThumbnailPath(path), false);
    }

    function stopPreview(): void {
        Wallpapers.reset();
        Colours.reset();
    }

    onEnableAnimationChanged: CUtils.writeFile(`${Paths.state}/wallpaper/enable_animation.txt`, enableAnimation ? "1" : "0")
    onWeVolumeChanged: weStore.writeAdapter()
    onWeSilentChanged: weStore.writeAdapter()
    Component.onCompleted: CUtils.mkdirp(`${Paths.state}/wallpaper`)

    list: [...Wallpapers.model.entries, ...weWallpapers.entries]
    key: "relativePath"
    useFuzzy: GlobalConfig.launcher.useFuzzy.wallpapers
    extraOpts: useFuzzy ? ({}) : ({
            forward: false
        })

    FileSystemModel {
        id: weWallpapers

        recursive: true
        path: root.wallpaperEngineDir
        filter: FileSystemModel.Files
        nameFilters: ["project.json"]
    }

    FileView {
        path: `${Paths.state}/wallpaper/enable_animation.txt`
        printErrors: false
        onLoaded: root.enableAnimation = text().trim() !== "0"
    }

    FileView {
        id: weStore

        path: `${Paths.state}/wallpaper/wallpaper-engine.json`
        printErrors: false
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: weAdapter

            property real volume: 0.15
            property bool silent: false
        }
    }
}
