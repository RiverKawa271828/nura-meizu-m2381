// SPDX-License-Identifier: GPL-3.0-or-later
// CompassDial.qml — the compass, rewritten as a self-contained control
// (2026-12-01, after the fast-rotation stutter and the wrong-source bug).
//
// Two design decisions came out of that round:
//  1. ONE place moves the dial. `disp` is advanced by a FrameAnimation
//     (vsync, once per rendered frame) using the measured angular velocity
//     as feed-forward plus a proportional pull toward the sensor angle. A
//     wall-clock timer re-eased on every sample before, which made the
//     motion speed up and stall ("一截一截"). Everything visual — ticks,
//     letters, readout — is bound to `disp`, so no second "counter-rotation"
//     group can drift out of phase.
//  2. The rose is drawn as ticks on a Canvas (one paint, rotated as a whole
//     afterwards) instead of ~70 QML items; the cardinal letters sit in the
//     same rotating item and counter-rotate by `disp` to stay upright.
//
// The angle semantics: 0 = the phone's top edge points north, increasing
// clockwise (east = 90). The fixed marker at the top of the dial is where
// the phone points, so the rose turns the other way.
import QtQuick
import QtQuick.Controls
import org.kde.kirigami as Kirigami

Item {
	id: root

	// sensor angle (deg) and its measured rate (deg/s) — heading is smoothed
	// upstream in C++, the rate is a low-passed estimate of real motion
	property real target: 0
	property real velocity: 0
	property bool available: true
	// device tilt (deg) from the accelerometer: the whole rose leans with
	// the phone, like the Android compasses do
	property real pitch: 0
	property real roll: 0

	// angle actually drawn
	property real disp: 0
	readonly property real diameter: Math.min(width, height) - Kirigami.Units.largeSpacing * 2
	readonly property real labelRadius: diameter * 0.36

	function shortest(a, b) { // signed shortest delta a-b, (-180,180]
		var d = (a - b) % 360;
		if (d > 180) d -= 360;
		if (d < -180) d += 360;
		return d;
	}
	function normalize(a) { return ((a % 360) + 360) % 360; }

	Component.onCompleted: disp = target

	FrameAnimation {
		running: root.visible
		onTriggered: {
			var dt = frameTime / 1000;
			if (!(dt > 0)) dt = 0.008;
			if (dt > 0.05) dt = 0.05;
			var err = root.shortest(root.target, root.disp);
			// feed-forward (keep moving at the real rate between samples)
			// + proportional term (close the accumulated gap)
			var step = root.velocity * dt + err * Math.min(1, dt * 14);
			root.disp = root.normalize(root.disp + step);
			if (Math.abs(err) < 0.03 && Math.abs(root.velocity) < 1)
				root.disp = root.target; // settle exactly, no endless creep
		}
	}

	// the rose leans with the device (3D rotations), and inside it the dial
	// spins by -heading; everything is bound to the same frame values, so
	// nothing can drift out of phase
	Item {
		id: tilt
		anchors.fill: parent
		transform: [
			Rotation {
				origin.x: tilt.width / 2
				origin.y: tilt.height / 2
				axis { x: 1; y: 0; z: 0 }
				angle: root.pitch
			},
			Rotation {
				origin.x: tilt.width / 2
				origin.y: tilt.height / 2
				axis { x: 0; y: 1; z: 0 }
				angle: -root.roll
			}
		]

	// face + ticks: painted once per size/theme change, then only rotated
	Item {
		id: rose
		anchors.fill: parent
		rotation: -root.disp

		Canvas {
			id: ticks
			anchors.centerIn: parent
			width: root.diameter
			height: width
			onWidthChanged: requestPaint()
			onHeightChanged: requestPaint()
			Connections {
				target: Kirigami.Theme
				function onTextColorChanged() { ticks.requestPaint() }
			}
			onPaint: {
				var ctx = getContext("2d");
				ctx.reset();
				var c = width / 2, r = width / 2 - 1;
				ctx.beginPath();
				ctx.arc(c, c, r, 0, 2 * Math.PI);
				ctx.fillStyle = String(Kirigami.Theme.alternateBackgroundColor);
				ctx.fill();
				ctx.lineWidth = 1.5;
				ctx.strokeStyle = String(Kirigami.Theme.disabledTextColor);
				ctx.stroke();
				for (var i = 0; i < 72; ++i) {
					var a = i * 5 * Math.PI / 180;
					var major = (i % 18) === 0;
					var mid = (i % 9) === 0;
					var outer = r - 4;
					var inner = r - (major ? 16 : mid ? 12 : 7);
					ctx.beginPath();
					ctx.moveTo(c + Math.sin(a) * inner, c - Math.cos(a) * inner);
					ctx.lineTo(c + Math.sin(a) * outer, c - Math.cos(a) * outer);
					ctx.lineWidth = major ? 2.5 : mid ? 1.5 : 1;
					ctx.strokeStyle = major ? String(Kirigami.Theme.textColor)
						: String(Kirigami.Theme.disabledTextColor);
					ctx.stroke();
				}
			}
		}

		// cardinal letters ride the rose but stay upright
		Repeater {
			model: ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
			Label {
				required property int index
				required property string modelData
				readonly property real angle: (index / 8) * 2 * Math.PI
				readonly property bool cardinal: (index % 2) === 0
				rotation: root.disp
				text: modelData
				color: index === 0 ? "#e01b24" : Kirigami.Theme.textColor
				opacity: cardinal ? 1.0 : 0.75
				font.pixelSize: cardinal ? Kirigami.Units.gridUnit * 1.15
					: Kirigami.Units.gridUnit * 0.85
				font.bold: true
				anchors.centerIn: parent
				anchors.verticalCenterOffset: -Math.cos(angle) * root.labelRadius
				anchors.horizontalCenterOffset: Math.sin(angle) * root.labelRadius
			}
		}
	}

	}

	// fixed index: where the phone points
	Kirigami.Icon {
		anchors {
			top: parent.top
			horizontalCenter: parent.horizontalCenter
			topMargin: (parent.height - root.diameter) / 2
		}
		source: "arrow-up"
		width: Kirigami.Units.iconSizes.small
		height: width
		color: Kirigami.Theme.highlightColor
	}

	// centre readout
	Kirigami.Heading {
		anchors.centerIn: parent
		level: 1
		visible: root.available
		text: Math.round(root.disp) + "°"
	}
	Kirigami.Heading {
		anchors.centerIn: parent
		level: 1
		visible: !root.available
		text: "—"
	}
	Label {
		anchors {
			centerIn: parent
			verticalCenterOffset: Kirigami.Units.gridUnit * 2.1
		}
		visible: root.available
		text: root.cardinalName(root.disp)
		opacity: 0.7
	}

	function cardinalName(deg) {
		var names = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"];
		return names[Math.round((((deg % 360) + 360) % 360) / 45) % 8];
	}
}
