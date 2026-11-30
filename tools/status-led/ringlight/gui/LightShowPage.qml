// SPDX-License-Identifier: GPL-3.0-or-later
// LightShowPage.qml — LED ring settings, FormCard style (plasma-settings
// look). Model (r14, user-defined): each mode's Switch IS the master
// control — ON arms it (boot show plays at boot + shake targets it, one
// mode at a time), OFF disarms (no boot show, shake silent, live show
// stopped); no mode armed = everything dark. Row tap previews for 10s
// (password-free). There is no separate lights-off control. All state
// lives in ringctl.bootMode (C++ Q_PROPERTY, NOTIFY-driven).
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

FormCard.FormCardPage {
	id: page
	title: qsTr("Light Show")

	readonly property var modes: [
		{ key: "chase",     name: qsTr("Chase"),     desc: qsTr("Symmetric pair, clockwise") },
		{ key: "flow",      name: qsTr("Flow"),      desc: qsTr("Comet with a dark gap") },
		{ key: "breath",    name: qsTr("Breath"),    desc: qsTr("Stepped sine, dark hold") },
		{ key: "alternate", name: qsTr("Alternate"), desc: qsTr("1/3/5 ↔ 2/4/6 blink") },
		{ key: "breath2",   name: qsTr("Breath2"),   desc: qsTr("1/3/5 vs 2/4/6 anti-phase breath") },
		{ key: "random",    name: qsTr("Random"),    desc: qsTr("Router-style random blinks") },
		{ key: "dice",      name: qsTr("Dice"),      desc: qsTr("Throw: lit lamps = value, 1-6") }
	]

	Kirigami.InlineMessage {
		Layout.fillWidth: true
		Layout.bottomMargin: Kirigami.Units.largeSpacing
		visible: true
		type: Kirigami.MessageType.Information
		text: ringctl.bootMode === "off"
			? qsTr("No mode armed")
			: qsTr("Armed: %1 — boot show + shake target").arg(ringctl.bootMode)
	}

	FormCard.FormHeader { title: qsTr("Modes") }

	FormCard.FormCard {
		autoSeparators: true

		Repeater {
			model: page.modes

			// Row tap = preview (10s, password-free); trailing Switch =
			// master control for this mode: ON = arm (pkexec prompts
			// every time, r6), OFF = disarm (pkexec too). The Switch
			// consumes its own clicks, so row-tap and switch stay
			// independent. Re-arm the binding after the imperative
			// toggle (imperative writes break it).
			// Delegate must be a DIRECT instance here: an inline component
			// DECLARATION inside Repeater is never picked up as the
			// delegate (its default property only receives instances —
			// r8 blank-list repro, qmlscene children 1 vs 4).
			FormCard.FormButtonDelegate {
				required property var modelData

				text: modelData.name
				description: modelData.desc
				onClicked: ringctl.preview(modelData.key)

				trailing: Switch {
					checked: ringctl.bootMode === modelData.key
					onToggled: {
						if (checked) {
							ringctl.select(modelData.key)
						} else {
							ringctl.lightsOff()
						}
						checked = Qt.binding(function() {
							return ringctl.bootMode === modelData.key
						})
					}
				}
			}
		}
	}

	FormCard.FormHeader { title: qsTr("Motion") }

	FormCard.FormCard {
		// Shake trigger switch: password-free by design — it only gates
		// reaction to shakes, no light state or unit enable involved.
		// The sensor daemon watches this file (default off).
		FormCard.FormSwitchDelegate {
			text: qsTr("Shake to play")
			description: qsTr("Shake the phone to play the armed mode once")
			checked: ringctl.sensorOn
			onToggled: ringctl.sensorSet(checked)
		}
	}
}
