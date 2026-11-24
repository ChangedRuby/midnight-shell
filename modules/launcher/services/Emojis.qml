pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import qs.utils
import "emojidata.js" as EmojiData

QtObject {
    id: root

    // The full list (~12k entries) is kept in emojidata.js; the panel only renders a
    // window of it, so cap what is handed to the list model (it diffs every value).
    readonly property int maxResults: 2000

    // Number of loaded emojis; bindings read it so they re-run once the list is in.
    property int count: 0
    property var frequencies: ({})
    property bool _loaded: false

    property Process reader: Process {
        running: false
        // The data file ships with caelestia-cli; the glob keeps this working across Python upgrades
        command: ["sh", "-c", "cat /usr/lib/python3*/site-packages/caelestia/data/emojis.txt"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.count = EmojiData.load(text);
                root._loaded = true;
            }
        }
    }

    // How many times each emoji was picked; the most used ones are listed first
    property FileView freqStore: FileView {
        printErrors: false
        path: `${Paths.state}/emoji-frequencies.json`
        onLoaded: {
            try {
                root.frequencies = JSON.parse(text()) || {};
            } catch (e) {
                root.frequencies = {};
            }
        }
    }

    function reload(): void {
        if (_loaded)
            return;
        reader.running = true;
        freqStore.reload();
    }

    function saveFrequencies(): void {
        freqStore.setText(JSON.stringify(frequencies));
    }

    function recordUsage(char: string): void {
        frequencies[char] = (frequencies[char] || 0) + 1;
        saveFrequencies();
    }

    function getSortedItems(): var {
        if (count === 0)
            return [];
        return EmojiData.sorted(GlobalConfig.launcher.favouriteEmojis || [], frequencies, maxResults);
    }

    function search(query: string): var {
        if (count === 0)
            return [];
        return EmojiData.search(query, maxResults);
    }
}
