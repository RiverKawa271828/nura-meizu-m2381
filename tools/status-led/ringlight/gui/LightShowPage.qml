// LightShowPage.qml — LED ring settings, FormCard style (plasma-settings
// look). Contract kept from r6: tapping a row previews it for 10 seconds
// (password-free, transient), the trailing Switch arms the boot animation
// (pkexec prompts EVERY time), Lights off is the master off. All state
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
			? qsTr("Boot animation: off")
			: qsTr("Boot animation: %1").arg(ringctl.bootMode)
	}

	FormCard.FormHeader { title: qsTr("Boot animation") }

	FormCard.FormCard {
		autoSeparators: true

		Repeater {
			model: page.modes

			// Row tap = preview; trailing Switch = arm (password each time).
			// The Switch consumes its own clicks, so the two affordances
			// stay independent. Unchecking must not stick: exactly one
			// switch stays on (or none, after Lights off) — re-arm the
			// binding (imperative writes break it).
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
							checked = Qt.binding(function() {
								return ringctl.bootMode === modelData.key
							})
						}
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
			description: qsTr("Shake the phone: dice throws once, other modes restart")
			checked: ringctl.sensorOn
			onToggled: ringctl.sensorSet(checked)
		}
	}

	FormCard.FormHeader { title: qsTr("Power") }

	FormCard.FormCard {
		FormCard.FormButtonDelegate {
			text: qsTr("Lights")

			// Master switch with explicit off/on flanks (user round 139):
			// checked = a mode is armed. Both directions prompt for the
			// password (arm/off symmetry, r6); re-arm the binding after
			// the imperative toggle like the mode rows do.
			trailing: RowLayout {
				spacing: Kirigami.Units.smallSpacing
				Label {
					text: qsTr("off")
					color: Kirigami.Theme.disabledTextColor
					font.pixelSize: 13
				}
				Switch {
					checked: ringctl.bootMode !== "off"
					onToggled: {
						if (checked)
							ringctl.masterOn()
						else
							ringctl.lightsOff()
						checked = Qt.binding(function() {
							return ringctl.bootMode !== "off"
						})
					}
				}
				Label {
					text: qsTr("on")
					color: ringctl.bootMode !== "off"
						? Kirigami.Theme.textColor
						: Kirigami.Theme.disabledTextColor
					font.pixelSize: 13
				}
			}
		}
	}
}
