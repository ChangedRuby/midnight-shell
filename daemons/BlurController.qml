import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.Scheme
import qs.services

Scope {
    id: root

    property bool cooldownPending
    property real lastBaseTransparency

    function reloadHyprRules(): void {
        const rule = `eval hl.layer_rule({ match = { namespace = "%1" }, %2 = %3 })`;
        const blur = Tokens.transparency.enabled && Tokens.transparency.blurEnabled && !Colours.forceOpaque;
        const ignoreAlpha = Math.max(0, Tokens.transparency.base - 0.03);
        const messages = [];
        for (const layer of ["caelestia-drawers", "caelestia-polkit", "caelestia-desktopLyricsOverlay"])
            messages.push(rule.arg(layer).arg("blur").arg(blur), rule.arg(layer).arg("ignore_alpha").arg(ignoreAlpha));
        messages.push(rule.arg("caelestia-shimeji").arg("no_anim").arg(true));
        Hypr.extras.batchMessage(messages);
    }

    function requestReloadHyprRules(): void {
        if (cooldownTimer.running) {
            cooldownPending = true;
        } else {
            reloadHyprRules();
            cooldownTimer.restart();
        }
    }

    Component.onCompleted: root.requestReloadHyprRules()

    Connections {
        function onConfigReloaded(): void {
            root.reloadHyprRules();
        }

        target: Hypr
    }

    Connections {
        function onEnabledChanged(): void {
            if (enabled)
                root.requestReloadHyprRules();
            else
                cAnimCompleteTimer.start();
        }

        function onBlurEnabledChanged(): void {
            root.requestReloadHyprRules();
        }

        function onBaseChanged(): void {
            if (root.lastBaseTransparency > Tokens.transparency.base)
                root.requestReloadHyprRules();
            else
                cAnimCompleteTimer.start();
            root.lastBaseTransparency = Tokens.transparency.base;
        }

        target: Tokens.transparency
    }

    Connections {
        function onForceOpaqueChanged(): void {
            root.requestReloadHyprRules();
        }

        target: Colours
    }

    Timer {
        id: cooldownTimer

        interval: 30
        onTriggered: {
            if (root.cooldownPending) {
                root.cooldownPending = false;
                root.reloadHyprRules();
                restart();
            }
        }
    }

    Timer {
        id: cAnimCompleteTimer

        interval: Tokens.anim.durations.expressiveSlowEffects
        onTriggered: root.requestReloadHyprRules()
    }
}
