// Network bar module — live NetworkManager data via Quickshell.Networking.
//
// No Process/polling anywhere: Networking.devices / .networks are reactive
// object models backed by NM's D-Bus signals, so every piece of UI below is
// a binding. Two idioms do the heavy lifting:
//
//  * .values — a model must be read through .values in JS; index access and
//    count are documented as non-reactive in bindings.
//  * functions for decisions, bindings for display — a click handler that
//    sets `target` then reads a derived *property* would see the stale
//    value (bindings re-evaluate on the next cycle, not synchronously).
//    `needsPsk(n)` reads live state at call time instead.
//
// Scanning lifetime is itself a binding: a Binding element ties
// wifi.scannerEnabled to `open`, so scans run only while the menu is
// visible, and a null wifi device (radio gone / backend None) never throws.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs
import qs.widgets.parts

ExpandingPanel {
    id: network

    menuWidth: 300
    menuHeight: 240

    // ==== glyph tables ====
    // MDI codepoints (verify against your nerd font if any show as tofu).
    readonly property var barsOpen: ["󰤟", "󰤢", "󰤥", "󰤨"]
    readonly property var barsLocked: ["󰤡", "󰤤", "󰤧", "󰤪"]
    readonly property string iconWifiOff: "󰤮"
    readonly property string iconWifiSearching: "󰖩"
    readonly property string iconEthernet: "󰈀"

    // ==== backend objects (reactive find over the device model) ====
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    // Wired wins the label when connected (higher route metric in practice).
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var current: network.wifi ? network.wifi.networks.values.find(n => n.connected) ?? null : null

    // Scan results sorted strongest-first. Reads .values (membership) plus
    // each .signalStrength, so it re-sorts when strengths update too.
    readonly property var scanList: network.wifi ? network.wifi.networks.values.slice().sort((a, b) => b.signalStrength - a.signalStrength) : []

    // scannerEnabled only while the menu is open. Binding (not `wifi.x: y`)
    // because `wifi` may be null now and appear later.
    Binding {
        target: network.wifi
        property: "scannerEnabled"
        value: network.open
    }

    // Real IPv4: Networking's device.address turns out to be the MAC, and
    // NMSettings is opaque in QML, so ask iproute2 while the panel is open.
    property string ipText: ""

    Process {
        id: ipProc
        command: ["ip", "-j", "-4", "addr", "show", "scope", "global"]
        running: network.open
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                try {
                    // No flatMap in quickshell's JS engine — plain loops.
                    const ifs = JSON.parse(text);
                    const parts = [];
                    for (let i = 0; i < ifs.length; i++) {
                        const addrs = ifs[i].addr_info || [];
                        for (let j = 0; j < addrs.length; j++) {
                            if (addrs[j].family === "inet")
                                parts.push(addrs[j].local);
                        }
                    }
                    network.ipText = parts.join("   ");
                } catch (e) {
                    console.warn("[net] ip parse failed:", e, "| raw:", text);
                    network.ipText = "";
                }
            }
        }
        onExited: (code, status) => {
            if (code !== 0)
                console.warn("[net] ip exited", code, status);
        }
    }

    // ==== selection / password-view state ====
    property var target: null
    property bool wrongPw: false
    onTargetChanged: network.wrongPw = false
    onOpenChanged: {
        if (!network.open) {
            network.target = null;
            network.wrongPw = false;
        }
        // Live scan results flow while open via the scannerEnabled Binding;
        // 0.3.2's Networking has no reenumerate()/refresh method.
    }

    // Live-value helpers (see header note on functions vs bindings).
    function isOpenNet(n) {
        return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe;
    }
    function needsPsk(n) {
        return n !== null && !network.isOpenNet(n) && !n.known;
    }
    // n.signalStrength is 0.0..1.0 -> 4 bars, locked variant if encrypted.
    function glyph(n) {
        const i = Math.min(3, Math.max(0, Math.ceil(n.signalStrength * 4) - 1));
        return network.isOpenNet(n) ? network.barsOpen[i] : network.barsLocked[i];
    }
    function shorten(s) {
        return s.length > 14 ? s.slice(0, 13) + "…" : s;
    }

    function icon() {
        if (network.wired)
            return network.iconEthernet;
        if (!network.wifi)
            return network.iconWifiOff;
        if (network.current)
            return network.glyph(network.current);
        if (!Networking.wifiEnabled)
            return network.iconWifiOff;
        if (network.wifi.state === ConnectionState.Connecting)
            return network.iconWifiSearching;
        return network.iconWifiOff;
    }

    function color() {
        if (network.wired)
            return Colors.success;
        if (!network.wifi)
            return Colors.surface;
        if (network.current)
            // Base color on strength??
            return;
        if (!Networking.wifiEnabled)
            return Colors.surface;
        if (network.wifi.state === ConnectionState.Connecting)
            return Colors.tertiary;
        return Colors.surface;
    }

    function connection() {
        if (Networking.connectivity !== NetworkConnectivity.Unknown) {
            return network.ipText;
        }
        return "Disconnected";
    }

    // ==== label: what are we connected to, right now ====
    labelContent: Component {
        Row {
            spacing: 8

            Text {
                color: network.color()
                font.pixelSize: Style.panelFontSize
                text: network.icon()
            }

            // Text {
            //     color: Colors.on_surface
            //     text: network.connection()
            // }
        }
    }

    // ==== menu: one surface, two views, switched by state ====
    menuContent: Component {
        Item {
            // The psk view owns the keyboard; the list view is everything else.
            Loader {
                anchors.fill: parent
                active: !network.needsPsk(network.target)
                sourceComponent: networkListView
            }
            Loader {
                anchors.fill: parent
                active: network.needsPsk(network.target)
                sourceComponent: networkPskView
            }

            // Connection failures are per-Network signals.
            Connections {
                target: network.target
                function onConnectionFailed(reason) {
                    network.wrongPw = reason === ConnectionFailReason.NoSecrets;
                }
            }

            // ---- view: network list ----
            Component {
                id: networkListView
                Column {
                    anchors.fill: parent
                    spacing: 4

                    Text {
                        color: network.color()
                        font.pixelSize: Style.menuHeaderFontSize
                        text: network.current ? "󰤨  " + network.current.name : network.wired ? network.iconEthernet + "  " + network.wired.name : "󰖪  Not connected"
                    }

                    Text {
                        color: Colors.on_surface_variant
                        font.pixelSize: Style.menuSubFontSize
                        text: {
                            if (network.ipText) {
                                return "IPv4  " + network.ipText;
                            }
                            return Networking.wifiEnabled ? "ipv4: none" : "wifi disabled";
                        }
                    }

                    Text {
                        color: Colors.on_surface_variant
                        font.pixelSize: Style.menuSubFontSize
                        text: {
                            const conn = NetworkConnectivity.toString(Networking.connectivity);
                            return (Networking.connectivity !== NetworkConnectivity.Unknown ? conn : "Not connected");
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Qt.alpha(Colors.outline_variant, 0.4)
                    }

                    // Flickable + Repeater rather than ListView: this Qt
                    // build only injects `required property modelData` for
                    // Repeater (and Variants), not for ListView over plain
                    // JS-array models — the log said "Required property
                    // modelData was not initialized" and drew blank rows.
                    Flickable {
                        id: netScroll
                        width: parent.width
                        height: parent.height - y - 4
                        boundsBehavior: Flickable.StopAtBounds
                        contentHeight: netList.implicitHeight
                        interactive: contentHeight > height
                        clip: true

                        Column {
                            id: netList
                            width: parent.width
                            spacing: 2

                            Repeater {
                                model: network.scanList

                                // Item root, not Row: fill-anchored children
                                // (background, MouseArea) inside a Row make Qt
                                // abandon layout entirely ("Row will not
                                // function"), which is what stacked the texts.
                                // The text sequence lives in a clean inner Row.
                                Item {
                                    id: netRow
                                    required property var modelData
                                    width: netList.width
                                    height: 22

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 6
                                        color: rowMouse.containsMouse ? Qt.alpha(Colors.on_surface, 0.08) : "transparent"
                                    }

                                    Row {
                                        id: netTexts
                                        anchors {
                                            left: parent.left
                                            right: parent.right
                                            verticalCenter: parent.verticalCenter
                                        }
                                        spacing: 6

                                        Text {
                                            width: 18
                                            color: netRow.modelData.connected ? Colors.primary : Colors.on_surface_variant
                                            font.pixelSize: Style.menuSubFontSize
                                            text: network.glyph(netRow.modelData)
                                        }

                                        Text {
                                            width: netTexts.width - 18 - statusText.implicitWidth - 2 * netTexts.spacing
                                            color: netRow.modelData.connected ? Colors.primary : Colors.on_surface
                                            elide: Text.ElideRight
                                            font.pixelSize: Style.menuSubFontSize
                                            text: netRow.modelData.name
                                        }

                                        Text {
                                            id: statusText
                                            color: Colors.on_surface_variant
                                            font.pixelSize: Style.menuSubFontSize
                                            text: netRow.modelData.connected ? "connected" : netRow.modelData.stateChanging ? "…" : ""
                                        }
                                    }

                                    MouseArea {
                                        id: rowMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            network.target = netRow.modelData;
                                            // Known or open network joins without a
                                            // dialog; needsPsk() reads live values,
                                            // so the switch to the psk view happens
                                            // via the view Loader's binding instead.
                                            if (!network.needsPsk(netRow.modelData))
                                                netRow.modelData.connect();
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ---- view: password entry for the target network ----
            Component {
                id: networkPskView
                Column {
                    anchors.fill: parent
                    spacing: 8

                    Row {
                        spacing: 8
                        Text {
                            color: Colors.on_surface_variant
                            text: network.target ? network.glyph(network.target) : ""
                        }
                        Text {
                            color: Colors.on_surface
                            font.pixelSize: Style.menuFontSize
                            text: network.target ? network.target.name : ""
                        }
                    }

                    Text {
                        color: Colors.on_surface_variant
                        font.pixelSize: Style.menuSubFontSize
                        text: network.target ? WifiSecurityType.toString(network.target.security) : ""
                    }

                    Rectangle {
                        width: parent.width
                        height: 30
                        radius: 6
                        color: Qt.alpha(Colors.surface, 0.6)
                        border.width: 1
                        border.color: network.wrongPw ? Colors.error : Qt.alpha(Colors.outline_variant, 0.8)

                        TextInput {
                            id: pskInput
                            anchors {
                                fill: parent
                                leftMargin: 8
                                rightMargin: 8
                                verticalCenter: parent.verticalCenter
                            }
                            clip: true
                            echoMode: TextInput.Password
                            color: Colors.on_surface
                            font.pixelSize: Style.menuSubFontSize
                            focus: true // popup has grabFocus: true
                            // live value: read from here, never stashed
                            onAccepted: if (network.target)
                                network.target.connectWithPsk(text)
                            onTextChanged: network.wrongPw = false
                        }
                    }

                    Text {
                        visible: network.wrongPw
                        color: Colors.error
                        font.pixelSize: Style.menuSubFontSize
                        text: "Wrong password"
                    }

                    Row {
                        spacing: 8

                        RectButton {
                            text: "Cancel"
                            filled: false
                            onClicked: network.target = null
                        }
                        RectButton {
                            text: network.target && network.target.stateChanging ? "Joining…" : "Connect"
                            filled: true
                            enabled: !(network.target && network.target.stateChanging)
                            onClicked: {
                                const t = network.target;
                                if (t)
                                    t.connectWithPsk(pskInput.text);
                            }
                        }
                    }
                }
            }
        }
    }
}
