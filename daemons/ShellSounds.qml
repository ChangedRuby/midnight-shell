import QtQuick
import Quickshell
import Caelestia.Services
import qs.services

// Sounds for events that no longer have a QML service of their own
Scope {
    Connections {
        function onRunningChanged(): void {
            if (Recorder.running)
                Audio.playVideoRecord();
            else
                Audio.playVideoStop();
        }

        target: Recorder
    }
}
