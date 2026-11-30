// SPDX-License-Identifier: GPL-3.0-or-later
// Main.qml — Meizu20-Tools shell: Kirigami page stack with one menu entry
// per tool, FormCard style (= plasma-settings look, addons are in the
// plasma-mobile stack already). The LED ring lives one level down so future
// tools can join the menu without crowding one flat list. All state lives in
// ringctl.bootMode (C++ Q_PROPERTY, NOTIFY-driven) — never call ringctl
// methods at QML-load time (r6: TypeError of null).
pragma ComponentBehavior: Bound
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

Kirigami.ApplicationWindow {
	id: root
	width: 400
	height: 700
	visible: true
	title: qsTr("Meizu20-Tools")

	pageStack.initialPage: MenuPage {}

	component MenuPage: FormCard.FormCardPage {
		title: qsTr("Meizu20-Tools")

		FormCard.FormCard {
			FormCard.FormButtonDelegate {
				text: qsTr("Light Show")
				description: ringctl.bootMode === "off"
					? qsTr("Boot LED animation off")
					: qsTr("Boot LED animation: %1").arg(ringctl.bootMode)
				icon.name: "weather-clear"
				onClicked: applicationWindow().pageStack.push(
					Qt.resolvedUrl("LightShowPage.qml"))
			}
			FormCard.FormButtonDelegate {
				text: qsTr("GNSS & Compass")
				description: qsTr("Position, GPS switch, compass")
				icon.name: "crosshairs"
				onClicked: applicationWindow().pageStack.push(
					Qt.resolvedUrl("GnssPage.qml"))
			}
			FormCard.FormButtonDelegate {
				text: qsTr("Network")
				description: qsTr("IP addresses, route and DNS")
				icon.name: "network-wired"
				onClicked: applicationWindow().pageStack.push(
					Qt.resolvedUrl("NetworkPage.qml"))
			}
		}
	}

	Component.onCompleted: ringctl.refresh()
}
