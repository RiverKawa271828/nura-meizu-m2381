// SPDX-License-Identifier: GPL-3.0-or-later
// BubbleLevel.qml — two-axis spirit level fed by the accelerometer.
// The GNSS page puts one vertical (pitch) to the left of the compass and one
// horizontal (roll) underneath, so the page doubles as a sensor test rig:
// bubble hard over = tilt beyond `range`, readout is the raw angle.
import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

Item {
	id: level

	property bool vertical: false
	property real angle: 0          // degrees, signed, from the accelerometer
	property real range: 45         // degrees at the end of the tube
	readonly property real fraction: Math.max(-1, Math.min(1, angle / range))

	implicitWidth: vertical ? Kirigami.Units.gridUnit * 1.6
		: Kirigami.Units.gridUnit * 12
	implicitHeight: vertical ? Kirigami.Units.gridUnit * 12
		: Kirigami.Units.gridUnit * 1.6

	Rectangle {
		id: tube
		anchors.centerIn: parent
		// the visible bar spans the whole slot: the page sizes the slot to the
		// compass diameter, so the tube must not be inset or it reads short
		width: level.vertical ? Kirigami.Units.gridUnit * 0.85 : parent.width
		height: level.vertical ? parent.height : Kirigami.Units.gridUnit * 0.85
		radius: Math.min(width, height) / 2
		color: Kirigami.Theme.alternateBackgroundColor
		border.width: 1
		border.color: Kirigami.Theme.disabledTextColor
	}

	// centre mark = "level"
	Rectangle {
		width: level.vertical ? tube.width * 0.7 : 1
		height: level.vertical ? 1 : tube.height * 0.7
		anchors.centerIn: tube
		color: Kirigami.Theme.disabledTextColor
		opacity: 0.7
	}

	Rectangle {
		id: bubble
		width: Math.min(tube.width, tube.height) * 0.8
		height: width
		radius: width / 2
		color: Kirigami.Theme.highlightColor
		opacity: 0.85
		x: level.vertical
			? tube.x + (tube.width - width) / 2
			: tube.x + (tube.width - width) / 2
				+ level.fraction * (tube.width - width) / 2
		// the vertical tube is inverted against the raw pitch sign: raising
		// the top edge must move the bubble up (user check 2026-12-01)
		y: level.vertical
			? tube.y + (tube.height - height) / 2
				+ level.fraction * (tube.height - height) / 2
			: tube.y + (tube.height - height) / 2
	}
}
