import QtQuick
import Caelestia.QuickShare

// The only file that imports the native module. Never reference this type by name: QuickShare.qml
// loads it by URL, so a module that fails to load does not take the shell down.
QtObject {
    readonly property QuickShareService service: QuickShareService
}
