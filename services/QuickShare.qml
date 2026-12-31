pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.Services

Singleton {
    id: root

    property bool isEnabled: QuickShareService.isEnabled
    property bool isVisible: QuickShareService.isVisible
    property var nearbyDevices: QuickShareService.nearbyDevices
    property var transferHistory: QuickShareService.transferHistory

    property string currentDeviceName: ""
    property string currentFileName: ""
    property string currentPinCode: ""

    function setEnabled(enabled: bool) {
        QuickShareService.isEnabled = enabled
    }

    function setVisible(visible: bool) {
        QuickShareService.isVisible = visible
    }

    function sendFile(deviceId: string, filePath: string) {
        QuickShareService.sendFile(deviceId, filePath)
    }

    function acceptIncomingTransfer() {
        QuickShareService.acceptIncomingTransfer()
    }

    function rejectIncomingTransfer() {
        QuickShareService.rejectIncomingTransfer()
    }

    function clearHistory() {
        QuickShareService.clearHistory()
    }

    function removeHistoryEntry(index: int) {
        QuickShareService.removeHistoryEntry(index)
    }

    function startBleWakeupBroadcast() {
        QuickShareService.startBleWakeupBroadcast()
    }

    function stopBleWakeupBroadcast() {
        QuickShareService.stopBleWakeupBroadcast()
    }

    // The prompt is a regular notification with actions. notify-send prints the chosen action
    // and closes the notification when interrupted.
    function showPrompt(body: string): void {
        prompt.pendingBody = body;
        if (prompt.running)
            prompt.signal(2); // SIGINT
        else
            prompt.start();
    }

    function closePrompt(): void {
        prompt.pendingBody = "";
        if (prompt.running)
            prompt.signal(2); // SIGINT
    }

    Process {
        id: prompt

        property string pendingBody

        function start(): void {
            const body = pendingBody;
            pendingBody = "";
            exec(["notify-send", "-a", "Quick Share", "-u", "critical", "-A", `decline=${qsTr("Decline")}`, "-A", `accept=${qsTr("Accept")}`, qsTr("Incoming file"), body]);
        }

        stdout: StdioCollector {
            onStreamFinished: {
                const action = text.trim();
                if (action === "accept")
                    QuickShareService.acceptIncomingTransfer();
                else if (action === "decline")
                    QuickShareService.rejectIncomingTransfer();
            }
        }
        onExited: {
            if (pendingBody)
                start();
        }
    }

    // Connect to C++ signals
    Component.onCompleted: {
        QuickShareService.incomingTransferRequested.connect(function(deviceName, fileName, fileSize) {
            console.log("Quick Share: Incoming transfer from " + deviceName + " - " + fileName)
            root.currentDeviceName = deviceName
            root.currentFileName = fileName
            let body = qsTr("%1 wants to share %2").arg(deviceName).arg(fileName)
            if (root.currentPinCode)
                body += qsTr("\nPIN: %1").arg(root.currentPinCode)
            root.showPrompt(body);
        })
        QuickShareService.incomingTransferPinReady.connect(function(pinCode) {
            root.currentPinCode = pinCode
            if (prompt.running)
                root.showPrompt(qsTr("%1 wants to share %2\nPIN: %3").arg(root.currentDeviceName).arg(root.currentFileName).arg(pinCode));
        })
        QuickShareService.errorOccurred.connect(function(message) {
            Toaster.toast(qsTr("Quick Share Error"), message, "error");
        })
        QuickShareService.transferFinished.connect(function(deviceId, success) {
            root.closePrompt();
            root.currentDeviceName = ""
            root.currentFileName = ""
            root.currentPinCode = ""
        })

        if (GlobalConfig.services.quickShareAutoStart) {
            root.setEnabled(true);
            root.setVisible(true);
        }
    }
}
