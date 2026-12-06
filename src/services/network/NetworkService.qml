pragma Singleton

import QtQuick
import Ateria.Network

// Shell-facing Wi-Fi facade. UI code never touches libnm objects directly.
QtObject {
    id: root

    readonly property bool available: WifiManager.available
    readonly property bool hasWifiDevice: WifiManager.wifiDevices.length > 0
    readonly property bool enabled: WifiManager.wifiEnabled
    readonly property bool hardwareEnabled: WifiManager.wifiHardwareEnabled
    readonly property bool scanning: WifiManager.scanning
    readonly property bool connected: WifiManager.connected
    readonly property bool wifiConnected: WifiManager.wifiConnected
    readonly property bool wiredConnected: WifiManager.wiredConnected
    readonly property bool hasInternet: WifiManager.hasInternet
    readonly property bool captivePortal: WifiManager.captivePortal
    readonly property bool limited: WifiManager.limitedConnectivity
    readonly property string ssid: WifiManager.connectedSsid
    readonly property int strength: WifiManager.connectedStrength
    readonly property var networks: WifiManager.networks
    readonly property var savedNetworks: WifiManager.savedNetworks
    readonly property bool busy: WifiManager.operationBusy
    readonly property string operation: WifiManager.currentOperation
    readonly property string lastError: WifiManager.lastError
    readonly property var devices: WifiManager.wifiDevices

    // Original facade names used by the ported Quick Settings pages.
    readonly property bool wifiEnabled: WifiManager.wifiEnabled
    readonly property bool wifiHardwareEnabled: WifiManager.wifiHardwareEnabled
    readonly property bool limitedConnectivity: WifiManager.limitedConnectivity
    readonly property var wifiNetworks: WifiManager.networks
    readonly property int wifiNetworkCount: WifiManager.networks.count
    readonly property var savedWifiNetworks: WifiManager.savedNetworks
    readonly property int savedWifiNetworkCount: WifiManager.savedNetworks.count
    readonly property bool operationBusy: WifiManager.operationBusy
    readonly property string currentOperation: WifiManager.currentOperation
    readonly property string selectedWifiDevice: WifiManager.selectedDevice
    readonly property var wifiDevices: WifiManager.wifiDevices
    readonly property string wifiIconName: root.iconName
    readonly property string wifiStatusText: root.statusText
    readonly property int securityOpen: WifiManager.Open
    readonly property int securityWep: WifiManager.Wep
    readonly property int securityWpaPersonal: WifiManager.WpaPersonal
    readonly property int securityWpa3Personal: WifiManager.Wpa3Personal
    readonly property int securityOwe: WifiManager.Owe
    readonly property int securityEnterprise: WifiManager.Enterprise

    readonly property string iconName: {
        if (!root.enabled)
            return "signal_wifi_off";
        if (!root.wifiConnected)
            return root.scanning ? "wifi_find" : "signal_wifi_statusbar_not_connected";
        if (root.captivePortal || root.limited)
            return "signal_wifi_bad";
        return root.signalIcon(root.strength);
    }

    readonly property string statusText: {
        if (!root.available)
            return "Unavailable";
        if (!root.hasWifiDevice)
            return "No adapter";
        if (!root.hardwareEnabled)
            return "Hardware disabled";
        if (!root.enabled)
            return "Off";
        return root.wifiConnected ? (root.ssid || "Connected") : "Not connected";
    }

    signal credentialsRequired(string networkId, string ssid, int security)
    signal networkConnected(string networkId, string ssid)
    signal networkDisconnected(string networkId)
    signal networkForgotten(string networkId)
    signal operationFailed(string operation, string message)
    signal networkAutoconnectChanged(string networkId, bool enabled)
    signal scanFinished(bool success, string message)

    function initialize() {
        return WifiManager.available;
    }

    function setEnabled(value: bool): bool {
        return WifiManager.setWifiEnabled(value);
    }

    function toggle(): bool {
        return root.setEnabled(!root.enabled);
    }

    function toggleWifi(): bool {
        return root.toggle();
    }

    function setWifiEnabled(value: bool): bool {
        return root.setEnabled(value);
    }

    function selectWifiDevice(interfaceName: string): bool {
        return WifiManager.selectDevice(interfaceName);
    }

    function addAndConnectWifi(ssid: string, password: string, security: int, hidden: bool): bool {
        return WifiManager.addAndConnect(ssid, password, security, hidden);
    }

    function cancelOperation(): void {
        WifiManager.cancelOperation();
    }

    function validatePassword(security: int, password: string): string {
        return WifiManager.validatePassword(security, password);
    }

    function securityLabel(security: int): string {
        return WifiManager.securityLabel(security);
    }

    function requiresPassword(security: int): bool {
        return security !== WifiManager.Open && security !== WifiManager.Owe;
    }

    function requestScan(): bool {
        return WifiManager.requestScan();
    }

    function connectNetwork(networkId: string): bool {
        return WifiManager.connectNetwork(networkId);
    }

    function connectWithPassword(networkId: string, password: string): bool {
        return WifiManager.connectNetworkWithPassword(networkId, password);
    }

    function disconnectNetwork(networkId: string): bool {
        return WifiManager.disconnectNetwork(networkId);
    }

    function forgetNetwork(networkId: string): bool {
        return WifiManager.forgetNetwork(networkId);
    }

    function setAutoconnect(networkId: string, value: bool): bool {
        return WifiManager.setAutoconnect(networkId, value);
    }

    function signalIcon(strength: int): string {
        if (strength >= 80)
            return "signal_wifi_4_bar";
        if (strength >= 60)
            return "network_wifi_3_bar";
        if (strength >= 40)
            return "network_wifi_2_bar";
        if (strength >= 20)
            return "network_wifi_1_bar";
        return "signal_wifi_0_bar";
    }

    property Connections managerConnections: Connections {
        target: WifiManager
        function onCredentialsRequired(networkId, ssid, security) {
            root.credentialsRequired(networkId, ssid, security);
        }
        function onNetworkConnected(networkId, ssid) {
            root.networkConnected(networkId, ssid);
        }
        function onNetworkDisconnected(networkId) {
            root.networkDisconnected(networkId);
        }
        function onNetworkForgotten(networkId) {
            root.networkForgotten(networkId);
        }
        function onOperationFailed(operation, message) {
            root.operationFailed(operation, message);
        }
        function onNetworkAutoconnectChanged(networkId, enabled) {
            root.networkAutoconnectChanged(networkId, enabled);
        }
        function onScanFinished(success, message) {
            root.scanFinished(success, message);
        }
    }
}
