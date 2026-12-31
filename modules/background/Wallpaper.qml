pragma ComponentBehavior: Bound

import QtQuick
import Caelestia
import Caelestia.Config
import Caelestia.Multimedia
import Caelestia.State
import QtQuick.Effects
import M3Shapes
import Caelestia.Scheme
import qs.components
import qs.components.widgets
import qs.services
import qs.utils

Item {
    id: root

    property string source: Wallpapers.current
    property Item current: null
    property bool completed
    property string settledSource: ""
    property var screen: null
    property bool weActive: false
    property string weDir: ""
    readonly property bool useTransitionShader: !Walls.enableAnimation && !source.toLowerCase().endsWith(".gif")

    function checkWE(path: string): void {
        if (!path) {
            weActive = false;
            return;
        }
        let dir = path.substring(0, path.lastIndexOf('/'));
        let projJson = dir + "/project.json";
        if (CUtils.fileExists(projJson)) {
            weDir = dir;
            weActive = true;
        } else {
            weActive = false;
        }
    }

    // Set by Background: false while the session is locked or a window is fullscreen on this monitor
    property bool playing: true

    // Colours exposes previewed schemes through the same properties
    readonly property bool isDynamicScheme: Colours.scheme.startsWith("dynamic")
    readonly property bool isDynamicMonochrome: root.isDynamicScheme && Colours.flavour === "monochrome"
    readonly property bool isHardScheme: Colours.scheme === "dynamic-hard" || Colours.flavour === "hard"
    readonly property bool shouldRecolor: !!(Config.background && Config.background["wallpaperRecolor"]) && (!root.isDynamicScheme || root.isDynamicMonochrome)

    readonly property var shapes: [MaterialShape.Circle, MaterialShape.Square, MaterialShape.Diamond, MaterialShape.ClamShell, MaterialShape.Pentagon, MaterialShape.Gem, MaterialShape.Clover4Leaf, MaterialShape.SoftBurst, MaterialShape.Cookie6Sided]

    function toFileUrl(path) {
        if (!path)
            return "";
        const clean = String(path).trim();
        if (clean.indexOf("file://") === 0)
            return clean;
        if (clean[0] === "/")
            return "file://" + clean;
        return Qt.resolvedUrl(clean);
    }

    Timer {
        id: coalesceTimer
        interval: 80
        repeat: false
        onTriggered: root.applySourceChange()
    }

    onSourceChanged: {
        checkWE(source);
        coalesceTimer.restart();
    }

    function applySourceChange() {
        if (useTransitionShader) {
            settledSource = source;
            one.state = "inactive";
            two.state = "inactive";
            current = transitionLoader;
            return;
        }

        if (source === settledSource && root.current && root.current.state === "active") {
            return;
        }

        settledSource = source;

        if (!settledSource) {
            one.state = "inactive";
            two.state = "inactive";
            current = null;
            return;
        }

        let nextLayer = null;
        let prevLayer = null;

        if (one.state === "active") {
            prevLayer = one;
            nextLayer = two;
        } else if (two.state === "active") {
            prevLayer = two;
            nextLayer = one;
        } else {
            prevLayer = null;
            nextLayer = one;
        }

        if (nextLayer.state === "background") {
            nextLayer.state = "inactive";
        }

        if (prevLayer) {
            prevLayer.state = "background";
        }

        nextLayer.path = settledSource;
        nextLayer.state = "active";
        root.current = nextLayer;
    }

    onUseTransitionShaderChanged: coalesceTimer.restart()

    Component.onCompleted: {
        if (source && useTransitionShader) {
            checkWE(source);
            settledSource = source;
            root.current = transitionLoader;
            completed = true;
        } else if (source) {
            checkWE(source);
            settledSource = source;
            one.path = settledSource;
            one.state = "active";
            root.current = one;
            completed = true;
        } else {
            completed = true;
        }
    }

    Loader {
        asynchronous: true
        anchors.fill: parent
        active: root.completed && !root.source
        sourceComponent: StyledRect {
            color: (Colours.palette && Colours.palette.surfaceContainer) || "transparent"
        }
    }

    // Caelestia's shader transitions (background.wallpaperTransition), used when the
    // shape reveal is off. GIFs always go through Img, Visual only shows their first frame.
    Loader {
        id: transitionLoader

        anchors.fill: parent
        active: root.useTransitionShader
        visible: active && !root.weActive

        layer.enabled: active && root.shouldRecolor
        layer.effect: MultiEffect {
            saturation: root.isDynamicMonochrome ? -1 : 0
            colorization: root.isDynamicMonochrome ? 0 : Config.background.wallpaperRecolorStrength
            colorizationColor: Colours.palette.primary
            contrast: root.isHardScheme ? 0.45 : 0
        }

        sourceComponent: WallpaperImpl {
            source: root.source
            playing: root.playing && !WallpaperPauser.paused
        }
    }

    Img {
        id: one
    }
    Img {
        id: two
    }

    component Img: Item {
        id: img

        property string path: ""
        state: "inactive"

        readonly property bool isGif: img.verifiedPath.toLowerCase().endsWith(".gif")
        readonly property bool isVideo: Images.isVideo(path)
        readonly property bool animsEnabled: Walls.enableAnimation
        readonly property string verifiedPath: path || ""
        readonly property int fadeMs: 400

        property bool renderActive: false

        anchors.fill: parent
        opacity: 0

        Timer {
            id: cleanupTimer
            interval: (img.animsEnabled && root.completed) ? 2600 : (img.fadeMs + 20)
            repeat: false
            onTriggered: img.state = "inactive"
        }

        states: [
            State {
                name: "active"
                PropertyChanges {
                    img.opacity: 1
                    img.z: 1
                    img.renderActive: true
                }
            },
            State {
                name: "background"
                PropertyChanges {
                    img.opacity: 1
                    img.z: 0
                    img.renderActive: true
                }
            },
            State {
                name: "inactive"
                PropertyChanges {
                    img.opacity: 0
                    img.z: 0
                    img.renderActive: false
                }
            }
        ]

        transitions: [
            Transition {
                from: "inactive"
                to: "active"
                enabled: root.completed && !img.animsEnabled
                NumberAnimation {
                    property: "opacity"
                    duration: img.fadeMs
                    easing.type: Easing.InOutQuad
                }
            }
        ]

        onStateChanged: {
            if (state === "active") {
                cleanupTimer.stop();
                if (animsEnabled && root.completed) {
                    maskRadius = 0;
                    maskAnim.restart();
                } else {
                    maskRadius = maxRadius;
                }
            } else if (state === "background") {
                cleanupTimer.restart();
                if (animsEnabled) {
                    maskRadius = maxRadius;
                    currentShape = root.shapes[Math.floor(Math.random() * root.shapes.length)];
                }
            } else {
                cleanupTimer.stop();
            }
        }

        Loader {
            id: maskLoader
            anchors.fill: parent
            active: img.animsEnabled

            sourceComponent: Item {
                id: maskContainer
                anchors.fill: parent

                readonly property Item maskSource: maskSourceItem

                Item {
                    id: maskWrapper
                    anchors.fill: parent
                    visible: img.needsMask
                    MaterialShape {
                        anchors.centerIn: parent
                        width: img.maxRadius * 2
                        height: img.maxRadius * 2
                        shape: img.currentShape
                        color: "white"
                        scale: img.maxRadius > 0 ? (img.maskRadius / img.maxRadius) : 0
                    }
                }

                ShaderEffectSource {
                    id: maskSourceItem
                    sourceItem: maskWrapper
                    anchors.fill: parent
                    hideSource: true
                    live: img.needsMask
                    visible: false
                }
            }
        }

        readonly property real maxRadius: Math.sqrt(width * width + height * height)
        property real maskRadius: 0
        property int currentShape: MaterialShape.Circle

        onMaxRadiusChanged: {
            if (!root.completed || (!maskAnim.running && (state === "active" || state === "background"))) {
                maskRadius = maxRadius;
            }
        }
        
        readonly property bool hasReadyContent: visual.ready || gifImg.status === Image.Ready
        readonly property bool needsMask: animsEnabled && img.z === 1 && hasReadyContent && img.maskRadius < (img.maxRadius - 1.5) && !!maskLoader.item

        Component.onCompleted: maskRadius = maxRadius

        Item {
            id: contentItem
            anchors.fill: parent
            opacity: root.weActive ? 0 : 1

            layer.enabled: img.needsMask || (root.shouldRecolor && img.renderActive)
            layer.effect: MultiEffect {
                maskEnabled: img.needsMask

                maskSource: maskLoader.item ? maskLoader.item.maskSource : null

                shadowEnabled: img.needsMask && !img.isVideo
                shadowColor: "black"
                shadowBlur: 1.0
                shadowVerticalOffset: 15
                shadowHorizontalOffset: 5

                saturation: (root.shouldRecolor && root.isDynamicMonochrome) ? -1 : 0
                colorization: (root.shouldRecolor && !root.isDynamicMonochrome) ? (Config.background ? Config.background["wallpaperRecolorStrength"] : 0) : 0
                colorizationColor: (Colours.palette && Colours.palette.primary) || "transparent"

                contrast: (root.shouldRecolor && root.isHardScheme) ? 0.45 : 0.0

                Behavior on saturation {
                    enabled: img.animsEnabled && img.state === "active"
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
                Behavior on colorization {
                    enabled: img.animsEnabled && img.state === "active"
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
                Behavior on contrast {
                    enabled: img.animsEnabled && img.state === "active"
                    Anim {
                        type: Anim.DefaultEffects
                    }
                }
                Behavior on colorizationColor {
                    enabled: img.animsEnabled && img.state === "active"
                    CAnim {}
                }
            }

            CachingAnimatedImage {
                id: gifImg
                anchors.fill: parent
                // Only GIFs go through the animated-image path; videos are handled
                // by the video channel loader below and must never reach AnimatedImage.
                path: img.isGif ? img.verifiedPath : ""
                playing: root.playing && !WallpaperPauser.paused
                visible: img.isGif && !img.isVideo
                asynchronous: true

                onStatusChanged: {
                    if (status === Image.Ready && img.isGif && img.verifiedPath === root.settledSource)
                        root.current = img;
                }
            }

            // Stills and videos. Visual picks the path from the file type: stills go
            // through its GPU cache, videos loop and stop/resume through `playing`.
            // GIFs stay on gifImg above because Visual only shows their first frame.
            Visual {
                id: visual

                anchors.fill: parent
                source: img.isGif ? "" : img.verifiedPath
                playing: img.isVideo && img.renderActive && root.playing && !WallpaperPauser.paused && PersistentState.wallpaperPlaying
                animate: false
                visible: !img.isGif

                onReadyChanged: {
                    if (ready && !img.isGif && img.verifiedPath === root.settledSource)
                        root.current = img;
                }
            }
        }

        Anim {
            id: maskAnim
            target: img
            property: "maskRadius"
            from: 0
            to: img.maxRadius
            type: Anim.Emphasized
            duration: 2500
        }
    }
}
