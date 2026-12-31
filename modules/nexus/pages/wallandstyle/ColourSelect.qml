import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("Colours")
    isSubPage: true

    function prettyName(name: string): string {
        return name.split("-").map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ");
    }

    ColumnLayout {
        id: layout

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // A dynamic scheme's flavours are what used to be its variants
        readonly property var currentScheme: Colours.schemes.find(s => s.name === Colours.scheme) ?? null

        Variants {
            id: schemeItems

            model: Colours.schemes.map(s => s.name)

            MenuItem {
                required property string modelData

                text: root.prettyName(modelData)
                onClicked: {
                    const scheme = Colours.schemes.find(s => s.name === modelData);
                    const flavours = scheme.flavours.map(f => f.flavour);
                    Colours.setScheme(modelData, flavours.includes(Colours.flavour) ? Colours.flavour : flavours[0]);
                }
            }
        }

        Variants {
            id: flavourItems

            model: layout.currentScheme?.flavours.map(f => f.flavour) ?? []

            MenuItem {
                required property string modelData

                text: root.prettyName(modelData)
                onClicked: Colours.setFlavour(modelData)
            }
        }

        SectionHeader {
            first: true
            text: Tr.tr("General")
        }

        ToggleRow {
            first: true
            Layout.fillWidth: true
            text: Tr.tr("Smart scheme mode")
            subtext: Tr.tr("Pick light or dark mode based on the wallpaper")
            checked: LibConfig.smartMode
            onToggled: LibConfig.smartMode = checked
        }

        ToggleRow {
            last: true
            Layout.fillWidth: true
            text: Tr.tr("Smart scheme flavour")
            subtext: Tr.tr("Derive the dynamic scheme flavour from the wallpaper")
            checked: LibConfig.smartFlavour
            onToggled: LibConfig.smartFlavour = checked
        }

        SectionHeader {
            text: qsTr("Scheme Settings")
        }

        SelectRow {
            first: true
            label: qsTr("Colour Scheme")
            subtext: qsTr("Select your base colour scheme style")
            menuItems: schemeItems.instances
            active: menuItems.find(m => m.modelData === Colours.scheme) ?? null
            fallbackText: root.prettyName(Colours.scheme)
        }

        SelectRow {
            last: true
            label: qsTr("Scheme Variant")
            subtext: qsTr("Select the color distribution algorithm")
            menuItems: flavourItems.instances
            active: menuItems.find(m => m.modelData === Colours.flavour) ?? null
            fallbackText: root.prettyName(Colours.flavour)
        }
    }
}
