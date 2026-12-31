pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config

Singleton {
    id: root

    // Null when the native module cannot be loaded, e.g. after a protobuf update and until the
    // shell is rebuilt. Loaded by URL so that such a failure stays here.
    property var service: null
    readonly property bool available: !!service

    readonly property bool isEnabled: service?.isEnabled ?? false
    readonly property bool isVisible: service?.isVisible ?? false
    readonly property var nearbyDevices: service?.nearbyDevices ?? []
    readonly property var transferHistory: service?.transferHistory ?? []

    property string currentDeviceName: ""
    property string currentFileName: ""
    property string currentPinCode: ""

    function setEnabled(enabled: bool) {
        if (!service) {
            if (enabled)
                warnUnavailable();
            return;
        }
        service.isEnabled = enabled;
    }

    function setVisible(visible: bool) {
        if (service)
            service.isVisible = visible;
    }

    function sendFile(deviceId: string, filePath: string) {
        service?.sendFile(deviceId, filePath);
    }

    function acceptIncomingTransfer() {
        service?.acceptIncomingTransfer();
    }

    function rejectIncomingTransfer() {
        service?.rejectIncomingTransfer();
    }

    function clearHistory() {
        service?.clearHistory();
    }

    function removeHistoryEntry(index: int) {
        service?.removeHistoryEntry(index);
    }

    function startBleWakeupBroadcast() {
        service?.startBleWakeupBroadcast();
    }

    function stopBleWakeupBroadcast() {
        service?.stopBleWakeupBroadcast();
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
                    root.service?.acceptIncomingTransfer();
                else if (action === "decline")
                    root.service?.rejectIncomingTransfer();
            }
        }
        onExited: {
            if (pendingBody)
                start();
        }
    }

    function warnUnavailable(): void {
        Toaster.toast(qsTr("Quick Share unavailable"), qsTr("Its module could not be loaded, rebuild the shell to use it"), "error");
    }

    Component.onCompleted: {
        const comp = Qt.createComponent("QuickShareBackend.qml");
        if (comp.status !== Component.Ready) {
            console.warn("Quick Share unavailable:", comp.errorString());
            if (GlobalConfig.services.quickShareAutoStart)
                warnUnavailable();
            return;
        }

        service = comp.createObject(root).service;

        if (GlobalConfig.services.quickShareAutoStart) {
            setEnabled(true);
            setVisible(true);
        }
    }

    Connections {
        function onIncomingTransferRequested(deviceName: string, fileName: string, fileSize: real): void {
            root.currentDeviceName = deviceName;
            root.currentFileName = fileName;
            let body = qsTr("%1 wants to share %2").arg(deviceName).arg(fileName);
            if (root.currentPinCode)
                body += qsTr("\nPIN: %1").arg(root.currentPinCode);
            root.showPrompt(body);
        }

        function onIncomingTransferPinReady(pinCode: string): void {
            root.currentPinCode = pinCode;
            if (prompt.running)
                root.showPrompt(qsTr("%1 wants to share %2\nPIN: %3").arg(root.currentDeviceName).arg(root.currentFileName).arg(pinCode));
        }

        function onErrorOccurred(message: string): void {
            Toaster.toast(qsTr("Quick Share Error"), message, "error");
        }

        function onTransferFinished(): void {
            root.closePrompt();
            root.currentDeviceName = "";
            root.currentFileName = "";
            root.currentPinCode = "";
        }

        target: root.service
    }
}
