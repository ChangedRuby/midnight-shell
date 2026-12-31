pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Blobs
import Caelestia.Config
import qs.components
import qs.modules.bar as Bar

Item {
    id: root

    required property Panels panels
    required property Bar.BarWrapper bar
    required property color color
    required property real smoothing
    required property real deformScale
    required property real borderThickness
    required property real borderRounding
    required property real sdfBorderOffset

    readonly property alias dashboard: dashBg
    readonly property alias launcher: launcherBg
    readonly property alias session: sessionBg
    readonly property alias sidebar: sidebarBg
    readonly property alias osd: osdBg
    readonly property alias notifications: notifsBg
    readonly property alias utilities: utilsBg
    readonly property alias popouts: popoutBg
    readonly property alias workspaceOverview: workspaceOverviewBg

    BlobGroup {
        id: blobGroup

        color: root.color
        smoothing: root.smoothing
    }

    BlobInvertedRect {
        anchors.fill: parent
        anchors.margins: -50 // Make border thicker to smooth out bulge from closed drawers
        group: GlobalConfig.appearance.islands ? null : blobGroup
        visible: !GlobalConfig.appearance.islands
        radius: root.borderRounding
        borderLeft: (Config.bar.position === "left" ? root.bar.implicitWidth : root.borderThickness) - anchors.margins - root.sdfBorderOffset
        borderRight: (Config.bar.position === "right" ? root.bar.implicitWidth : root.borderThickness) - anchors.margins - root.sdfBorderOffset
        borderTop: (Config.bar.position === "top" ? root.bar.implicitHeight : root.borderThickness) - anchors.margins - root.sdfBorderOffset
        borderBottom: (Config.bar.position === "bottom" ? root.bar.implicitHeight : root.borderThickness) - anchors.margins - root.sdfBorderOffset
    }

    BlobRect {
        visible: GlobalConfig.appearance.islands
        group: GlobalConfig.appearance.islands ? blobGroup : null
        x: root.bar.x
        y: root.bar.y
        implicitWidth: root.bar.width
        implicitHeight: root.bar.height
        radius: Tokens.rounding.extraLarge
        deformScale: (0.1 * root.deformScale) / 10000
    }

    PanelBg {
        id: dashBg

        panel: root.panels.dashboard
        deformAmount: 0.1
    }

    PanelBg {
        id: launcherBg

        panel: root.panels.launcher
        deformAmount: 0.1
    }

    PanelBg {
        id: sessionBg

        panel: root.panels.sessionWrapper
        deformAmount: 0.2
        x: root.panels.sessionWrapper.x + root.panels.leftMargin
        implicitWidth: root.panels.sessionWrapper.width
    }

    PanelBg {
        id: sidebarBg

        panel: root.panels.sidebar
        deformAmount: 0.03
        implicitHeight: panel.height * (1 / rawDeformMatrix.m22) + 2
        
        property bool connectedToPopout: (Config.bar.position === "top" || Config.bar.position === "bottom") && root.panels.popouts.sidebarOpen && root.panels.popouts.currentSection === "end" && root.panels.popouts.implicitWidth <= Tokens.sizes.sidebar.width + 1 && !root.panels.popouts.isDockPopout
        
        exclude: {
            let arr = [];
            if (root.panels.sidebar.offsetScale <= 0.08) arr.push(utilsBg);
            if (connectedToPopout) arr.push(popoutBg);
            return arr;
        }
        
        topLeftRadius: GlobalConfig.appearance.islands ? radius : ((Config.bar.position === "top" && connectedToPopout) ? 0 : (Config.bar.position === "bottom" ? Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius : radius))
        topRightRadius: GlobalConfig.appearance.islands ? radius : ((Config.bar.position === "top" && connectedToPopout) ? 0 : (Config.bar.position === "bottom" ? Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius : radius))
        bottomLeftRadius: GlobalConfig.appearance.islands ? radius : ((Config.bar.position === "bottom" && connectedToPopout) ? 0 : (Config.bar.position === "right" ? radius : Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius))
        bottomRightRadius: GlobalConfig.appearance.islands ? radius : ((Config.bar.position === "bottom" && connectedToPopout) ? 0 : (Config.bar.position === "right" ? Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius : radius))
    }

    PanelBg {
        id: osdBg

        panel: root.panels.osdWrapper
        deformAmount: 0.25
        x: root.panels.osdWrapper.x + root.panels.leftMargin
        implicitWidth: root.panels.osdWrapper.width
    }

    PanelBg {
        id: workspaceOverviewBg
        
        panel: root.panels.workspaceOverview
        deformAmount: 0.03
        
        exclude: []
        
        property bool isAnchoredRight: Config.bar.position === "right"
        topRightRadius: GlobalConfig.appearance.islands ? radius : (!isAnchoredRight ? radius : Math.max(0, Math.min(1, root.panels.workspaceOverview.offsetScale / 0.3)) * radius)
        bottomRightRadius: GlobalConfig.appearance.islands ? radius : (!isAnchoredRight ? radius : Math.max(0, Math.min(1, root.panels.workspaceOverview.offsetScale / 0.3)) * radius)
        topLeftRadius: GlobalConfig.appearance.islands ? radius : (isAnchoredRight ? radius : Math.max(0, Math.min(1, root.panels.workspaceOverview.offsetScale / 0.3)) * radius)
        bottomLeftRadius: GlobalConfig.appearance.islands ? radius : (isAnchoredRight ? radius : Math.max(0, Math.min(1, root.panels.workspaceOverview.offsetScale / 0.3)) * radius)
    }

    PanelBg {
        id: notifsBg

        panel: root.panels.notifications
    }

    PanelBg {
        id: utilsBg

        panel: root.panels.utilities
        deformAmount: root.panels.sidebar.visible ? 0.1 : 0.15
        exclude: root.panels.sidebar.offsetScale > 0.08 ? [] : [sidebarBg]
        topLeftRadius: GlobalConfig.appearance.islands ? radius : (Config.bar.position === "right" ? radius : (Config.bar.position === "bottom" ? radius : Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius))
        topRightRadius: GlobalConfig.appearance.islands ? radius : (Config.bar.position === "right" ? Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius : (Config.bar.position === "bottom" ? radius : Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius))
        bottomLeftRadius: GlobalConfig.appearance.islands ? radius : (Config.bar.position === "bottom" ? Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius : radius)
        bottomRightRadius: GlobalConfig.appearance.islands ? radius : (Config.bar.position === "bottom" ? Math.max(0, Math.min(1, root.panels.sidebar.offsetScale / 0.3)) * radius : radius)
    }

    PanelBg {
        id: popoutBg

        // Extra width/height to prevent dynamic movement deformation partially detaching panel from bar
        property real extraShift: root.panels.popouts.isDetached ? 0 : 0.2
        property bool connectedToSidebar: (root.bar.position === "top" || root.bar.position === "bottom") && root.panels.popouts.sidebarOpen && root.panels.popouts.currentSection === "end" && root.panels.popouts.implicitWidth <= Tokens.sizes.sidebar.width + 1 && !root.panels.popouts.isDockPopout

        panel: root.panels.popoutsWrapper
        deformAmount: connectedToSidebar ? 0.03 : (root.panels.popouts.isDetached ? 0.05 : root.panels.popouts.hasCurrent ? 0.15 : 0.1)
        exclude: connectedToSidebar ? [sidebarBg] : []
        
        x: {
            const baseX = root.panels.popoutsWrapper.x + root.panels.popouts.x + root.panels.leftMargin;
            if (root.bar.position === "left")
                return baseX - root.panels.popouts.implicitWidth * extraShift;
            return baseX;
        }
        implicitWidth: {
            if (root.bar.position === "left" || root.bar.position === "right")
                return root.panels.popouts.implicitWidth * (1 + extraShift);
            return root.panels.popouts.implicitWidth;
        }
        
        bottomLeftRadius: GlobalConfig.appearance.islands ? radius : ((root.bar.position === "top" && connectedToSidebar) ? 0 : radius)
        bottomRightRadius: GlobalConfig.appearance.islands ? radius : ((root.bar.position === "top" && connectedToSidebar) ? 0 : radius)
        topLeftRadius: GlobalConfig.appearance.islands ? radius : ((root.bar.position === "bottom" && connectedToSidebar) ? 0 : radius)
        topRightRadius: GlobalConfig.appearance.islands ? radius : ((root.bar.position === "bottom" && connectedToSidebar) ? 0 : radius)

        y: {
            const baseY = root.panels.popoutsWrapper.y + root.panels.popouts.y + root.panels.topMargin;
            if (root.bar.position === "top")
                return baseY - root.panels.popouts.implicitHeight * extraShift;
            if (root.bar.position === "bottom" && connectedToSidebar)
                return baseY - Tokens.spacing.medium - 10;
            return baseY;
        }
        implicitHeight: {
            if (root.bar.position === "top" || root.bar.position === "bottom") {
                let h = root.panels.popouts.implicitHeight * (1 + extraShift);
                if (connectedToSidebar) h += Tokens.spacing.medium + 10;
                return h;
            }
            return root.panels.popouts.implicitHeight;
        }

        Behavior on extraShift {
            Anim {
                type: Anim.DefaultSpatial
            }
        }
    }

    component PanelBg: BlobRect {
        required property Item panel
        property real deformAmount: 0.15

        visible: panel.visible
        group: panel.visible ? blobGroup : null
        x: panel.x + root.panels.leftMargin
        y: panel.y + root.panels.topMargin
        implicitWidth: panel.width
        implicitHeight: panel.height
        radius: Tokens.rounding.extraLarge
        deformScale: (deformAmount * root.deformScale) / 10000
    }
}
