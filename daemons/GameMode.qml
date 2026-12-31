import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import Caelestia.State
import qs.services
import qs.utils

Scope {
    id: root

    readonly property bool enabled: RuntimeState.gameMode

    property bool _autoEnabled: false

    Binding {
        target: Colours
        property: "forceOpaque"
        value: RuntimeState.gameMode && GlobalConfig.utilities.gameMode.disableShellTransparency
    }

    function evaluateAutoEnable(): void {
        const regexes = GlobalConfig.utilities.gameMode.autoEnableRegexes;
        if (!GlobalConfig.utilities.gameMode.autoEnable || regexes.length === 0) {
            if (_autoEnabled) {
                _autoEnabled = false;
                RuntimeState.gameMode = false;
            }
            return;
        }

        let isRunning = false;
        for (const toplevel of Hyprland.toplevels.values) {
            if (toplevel.lastIpcObject && Strings.testRegexList(regexes, toplevel.lastIpcObject.class)) {
                isRunning = true;
                break;
            }
        }

        if (_autoEnabled !== isRunning) {
            _autoEnabled = isRunning;
            RuntimeState.gameMode = isRunning;
        }
    }

    // Only poll while auto-enable is actually configured (it was an unconditional 500 ms wakeup)
    Timer {
        interval: 2000
        repeat: true
        running: GlobalConfig.utilities.gameMode.autoEnable && GlobalConfig.utilities.gameMode.autoEnableRegexes.length > 0
        onTriggered: root.evaluateAutoEnable()
    }

    Connections {
        function onValuesChanged(): void {
            root.evaluateAutoEnable();
        }

        target: Hyprland.toplevels
    }

    Connections {
        target: GlobalConfig.utilities.gameMode
        function onAutoEnableChanged(): void { root.evaluateAutoEnable(); }
        function onAutoEnableRegexesChanged(): void { root.evaluateAutoEnable(); }
    }

    function setDynamicConfs(): void {
        const gameModeConfig = GlobalConfig.utilities.gameMode;
        let options = {};
        if (gameModeConfig.disableHyprlandAnimations) options["animations:enabled"] = 0;
        if (gameModeConfig.disableHyprlandShadows) options["decoration:shadow:enabled"] = 0;
        if (gameModeConfig.disableHyprlandBlur) options["decoration:blur:enabled"] = 0;
        if (gameModeConfig.disableHyprlandGaps) {
            options["general:gaps_in"] = 0;
            options["general:gaps_out"] = 0;
            options["general:border_size"] = 1;
            options["decoration:rounding"] = 0;
        }
        options["general:allow_tearing"] = 1;

        if (gameModeConfig.disableWindowTransparency) {
            options["decoration:active_opacity"] = 1;
            options["decoration:inactive_opacity"] = 1;
            options["decoration:fullscreen_opacity"] = 1;
        }

        // Extra options from gameMode.options (Caelestia) win over the toggles above.
        Object.assign(options, gameModeConfig.options);

        Hypr.extras.applyOptions(options);

        if (gameModeConfig.disableWindowTransparency) {
            if (Hypr.usingLua) {
                Hypr.extras.batchMessage([`eval hl.window_rule({ match = { class = ".*" }, opaque = true })`]);
            } else {
                Hypr.extras.batchMessage([`keyword windowrulev2 opaque, class:.*`]);
            }
        }
    }

    Connections {
        function onGameModeChanged(): void {
            if (RuntimeState.gameMode) {
                root.setDynamicConfs();
                if (GlobalConfig.utilities.toasts.gameModeChanged)
                    Toaster.toast(Tr.tr("Game mode enabled"), Tr.tr("Disabled Hyprland animations, blur, gaps and shadows"), "gamepad");
            } else {
                Hypr.extras.message("reload");
                if (GlobalConfig.utilities.toasts.gameModeChanged)
                    Toaster.toast(Tr.tr("Game mode disabled"), Tr.tr("Hyprland settings restored"), "gamepad");
            }
        }

        target: RuntimeState
    }

    Connections {
        function onConfigReloaded(): void {
            if (RuntimeState.gameMode)
                root.setDynamicConfs();
        }

        target: Hypr
    }

    InternalIpc.Handler {
        function isEnabled(): bool {
            return RuntimeState.gameMode;
        }

        function toggle(): void {
            RuntimeState.gameMode = !RuntimeState.gameMode;
        }

        function enable(): void {
            RuntimeState.gameMode = true;
        }

        function disable(): void {
            RuntimeState.gameMode = false;
        }

        target: "gameMode"
    }
}
