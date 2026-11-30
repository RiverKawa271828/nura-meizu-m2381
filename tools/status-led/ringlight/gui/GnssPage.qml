// SPDX-License-Identifier: GPL-3.0-or-later
// GnssPage.qml — location switch (top) + live compass (middle) + position
// data (bottom), FormCard style.
//
// Data plane (r20), zero new privileged surface:
//  - GPS switch + position: gnssctl talks to ModemManager over the system
//    bus. The switch moves only the GPS bits of Location.Setup (3GPP
//    cell-id location is left alone; allow_active=yes, no prompt), and the
//    position is MM's own gps-nmea entry parsed in C++ (GGA). geoclue is
//    NOT used: this modem rejects the AGPS bits geoclue asks for in the
//    same call, so geoclue can never enable GPS here.
//  - Compass: gnssctl's libssc rotation-vector feed (ADSP fuses
//    accel+gyro+magnetometer). The rose rotates like a real compass; the
//    fixed index at the top is where the phone points.
//
// Coordinate standards (user 2026-11-30): China's map apps use GCJ-02
// ("火星坐标"), offset from WGS-84 by up to a few hundred metres. The GNSS
// fix is WGS-84, so every latitude/longitude group is labelled with its
// datum and the page also shows the GCJ-02 conversion (standard
// Krasovsky-ellipsoid transform, applied only inside China's bounding box;
// outside it there is no offset and the two datums coincide).
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kirigamiaddons.formcard as FormCard

FormCard.FormCardPage {
	id: page
	title: qsTr("GNSS & Compass")

	// compass + position only while the page exists (pageOpened/pageClosed
	// also assert/release the ModemManager GPS engine)
	Component.onCompleted: gnssctl.pageOpened()
	Component.onDestruction: gnssctl.pageClosed()

	// ---- GCJ-02 (Mars coordinates) conversion --------------------------
	// Standard open implementation on the Krasovsky 1940 ellipsoid. Only
	// meaningful inside China's bounding box; elsewhere it is a no-op (the
	// offset is a national map regulation, not physics).
	function outOfChina(lat, lon) {
		return !(lon > 73.66 && lon < 135.05 && lat > 3.86 && lat < 53.55);
	}
	function transformLat(x, y) {
		var ret = -100.0 + 2.0 * x + 3.0 * y + 0.2 * y * y
			+ 0.1 * x * y + 0.2 * Math.sqrt(Math.abs(x));
		ret += (20.0 * Math.sin(6.0 * x * Math.PI)
			+ 20.0 * Math.sin(2.0 * x * Math.PI)) * 2.0 / 3.0;
		ret += (20.0 * Math.sin(y * Math.PI)
			+ 40.0 * Math.sin(y / 3.0 * Math.PI)) * 2.0 / 3.0;
		ret += (160.0 * Math.sin(y / 12.0 * Math.PI)
			+ 320.0 * Math.sin(y * Math.PI / 30.0)) * 2.0 / 3.0;
		return ret;
	}
	function transformLon(x, y) {
		var ret = 300.0 + x + 2.0 * y + 0.1 * x * x
			+ 0.1 * x * y + 0.1 * Math.sqrt(Math.abs(x));
		ret += (20.0 * Math.sin(6.0 * x * Math.PI)
			+ 20.0 * Math.sin(2.0 * x * Math.PI)) * 2.0 / 3.0;
		ret += (20.0 * Math.sin(x * Math.PI)
			+ 40.0 * Math.sin(x / 3.0 * Math.PI)) * 2.0 / 3.0;
		ret += (150.0 * Math.sin(x / 12.0 * Math.PI)
			+ 300.0 * Math.sin(x / 30.0 * Math.PI)) * 2.0 / 3.0;
		return ret;
	}
	// WGS-84 -> GCJ-02; returns { lat, lon, inChina }
	function wgs2gcj(lat, lon) {
		if (outOfChina(lat, lon))
			return { lat: lat, lon: lon, inChina: false };
		var a = 6378245.0;
		var ee = 0.00669342162296594323;
		var dLat = transformLat(lon - 105.0, lat - 35.0);
		var dLon = transformLon(lon - 105.0, lat - 35.0);
		var radLat = lat / 180.0 * Math.PI;
		var magic = 1 - ee * Math.sin(radLat) * Math.sin(radLat);
		var sqrtMagic = Math.sqrt(magic);
		dLat = (dLat * 180.0) / ((a * (1 - ee)) / (magic * sqrtMagic) * Math.PI);
		dLon = (dLon * 180.0) / (a / sqrtMagic * Math.cos(radLat) * Math.PI);
		return { lat: lat + dLat, lon: lon + dLon, inChina: true };
	}
	readonly property var gcj: gnssctl.fix
		? wgs2gcj(gnssctl.lat, gnssctl.lon)
		: ({ lat: NaN, lon: NaN, inChina: false })

	function cardinal(deg) {
		var names = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"];
		return names[Math.round((((deg % 360) + 360) % 360) / 45) % 8];
	}

	// ---- top: the switch -----------------------------------------------
	FormCard.FormCard {
		FormCard.FormSwitchDelegate {
			text: qsTr("Location / GPS")
			description: gnssctl.gpsOn
				? qsTr("On — GNSS runs while this page is open")
				: qsTr("Off — GPS engine shut down")
			checked: gnssctl.gpsOn
			onToggled: {
				gnssctl.setGps(checked);
				checked = Qt.binding(function() { return gnssctl.gpsOn });
			}
		}
	}

	Kirigami.InlineMessage {
		Layout.fillWidth: true
		Layout.topMargin: Kirigami.Units.smallSpacing
		Layout.bottomMargin: Kirigami.Units.smallSpacing
		visible: true
		type: !gnssctl.gpsOn ? Kirigami.MessageType.Warning
			: gnssctl.fix ? Kirigami.MessageType.Positive
			: Kirigami.MessageType.Information
		text: !gnssctl.gpsOn ? qsTr("GPS is off")
			: gnssctl.fix ? qsTr("Position fix acquired")
			: qsTr("Searching for satellites — a fix needs a view of the sky")
	}

	// ---- middle: the compass -------------------------------------------
	// Style + rotation logic adapted from AsteroidOS asteroid-compass
	// (src/main.qml, GPL-3.0-or-later, © 2017 Florent Revest, 2022 Darrel
	// Griët, 2026 Timo Könnecke): the letter ring is one Item rotated by
	// -heading while each glyph is rotated back by +heading to stay
	// upright, and a fixed caret at the top marks where the phone points.
	// Only the data source differs: instead of QtSensors it is gnssctl's
	// libssc rotation-vector azimuth (ADSP-fused, already calibrated).
	Item {
		id: compassItem
		Layout.fillWidth: true
		Layout.preferredHeight: Kirigami.Units.gridUnit * 15

		readonly property real dialSize: Math.min(width, height) - Kirigami.Units.largeSpacing * 2
		readonly property real ringRadius: dialSize * 0.36
		readonly property real head: gnssctl.compassReady ? gnssctl.heading : 0

		Rectangle {
			anchors.centerIn: parent
			width: compassItem.dialSize
			height: width
			radius: width / 2
			color: Kirigami.Theme.alternateBackgroundColor
			border.width: 1.5
			border.color: Kirigami.Theme.disabledTextColor
		}

		// rotating rose: 8 cardinal labels on a circle
		Item {
			id: outerRing
			anchors.fill: parent
			rotation: -compassItem.head
			// rotv reports at 5 Hz: a fixed-duration rotation animation
			// lands, stops and jumps again (looked janky). SmoothedAnimation
			// retargets on every sample instead, so the dial keeps moving
			// continuously; wrapping is handled in C++ (angle_norm).
			Behavior on rotation {
				SmoothedAnimation {
					velocity: 600
					maximumEasingTime: 260
					reversingMode: SmoothedAnimation.Immediate
				}
			}

			Repeater {
				model: 8
				Label {
					required property int index
					readonly property var angle: (index / 8) * 2 * Math.PI
					readonly property var ticks: ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
					rotation: compassItem.head // keep glyphs upright
					text: ticks[index]
					color: index === 0 ? "#e01b24" : Kirigami.Theme.textColor
					font.pixelSize: index % 2 ? Kirigami.Units.gridUnit * 0.9
						: Kirigami.Units.gridUnit * 1.2
					font.bold: true
					anchors.centerIn: parent
					anchors.verticalCenterOffset: -Math.cos(angle) * compassItem.ringRadius
					anchors.horizontalCenterOffset: Math.sin(angle) * compassItem.ringRadius
				}
			}
		}

		// centre readout
		Kirigami.Heading {
			anchors.centerIn: parent
			level: 1
			visible: gnssctl.compassReady
			text: Math.round(gnssctl.heading) + "°"
		}
		Kirigami.Heading {
			anchors.centerIn: parent
			level: 1
			visible: !gnssctl.compassReady
			text: "—"
		}
		Label {
			anchors {
				centerIn: parent
				verticalCenterOffset: Kirigami.Units.gridUnit * 2.1
			}
			visible: gnssctl.compassReady
			text: page.cardinal(gnssctl.heading)
			opacity: 0.7
		}

		// fixed index at the top = the phone's heading reference
		Kirigami.Icon {
			anchors {
				top: parent.top
				horizontalCenter: parent.horizontalCenter
				topMargin: (parent.height - compassItem.dialSize) / 2
			}
			source: "arrow-up"
			width: Kirigami.Units.iconSizes.small
			height: width
			color: Kirigami.Theme.highlightColor
		}
	}

	Kirigami.InlineMessage {
		Layout.fillWidth: true
		Layout.topMargin: Kirigami.Units.smallSpacing
		visible: !gnssctl.compassReady
		type: Kirigami.MessageType.Information
		text: qsTr("Compass sensor not ready")
	}

	// calibration: the ADSP azimuth is magnetic-north relative plus this
	// unit's own mount/calibration bias (measured 2026-12-01: our 10 deg vs
	// Xiaomi 85 / iPhone 91 on the same heading) — pin it once against a
	// known direction and it is remembered
	FormCard.FormHeader { title: qsTr("Compass calibration") }

	FormCard.FormCard {
		FormCard.FormSectionText {
			text: qsTr("1. Wave the phone in a figure-8 (or turn it once around all axes) so the sensor cancels its own magnetic bias.\n2. Aim the phone at a known direction — real north, or the same direction your other device reads.\n3. Point at north + tap the first button, or dial the slider until the degrees match your reference. The offset is saved.")
		}
		FormCard.FormButtonDelegate {
			text: qsTr("Set current direction as north")
			description: qsTr("Aim at north, then tap")
			icon.name: "crosshairs"
			onClicked: gnssctl.setNorth()
		}
		FormCard.FormSliderDelegate {
			id: offsetSlider
			label: qsTr("Heading offset")
			from: -180
			to: 180
			stepSize: 1
			value: gnssctl.headingOffset > 180 ? gnssctl.headingOffset - 360
				: gnssctl.headingOffset
			onMoved: {
				gnssctl.setHeadingOffset(value);
				value = Qt.binding(function() {
					return gnssctl.headingOffset > 180
						? gnssctl.headingOffset - 360
						: gnssctl.headingOffset;
				});
			}
		}
		FormCard.FormTextDelegate {
			text: qsTr("Applied offset")
			description: Math.abs(gnssctl.headingOffset) < 0.05
				? qsTr("none (raw sensor north)")
				: (gnssctl.headingOffset > 180
					? (gnssctl.headingOffset - 360).toFixed(0)
					: gnssctl.headingOffset.toFixed(0)) + "°"
		}
		FormCard.FormButtonDelegate {
			text: qsTr("Reset offset")
			visible: Math.abs(gnssctl.headingOffset) >= 0.05
			icon.name: "edit-reset"
			onClicked: gnssctl.resetNorth()
		}
	}

	// ---- bottom: the data ----------------------------------------------
	FormCard.FormHeader { title: qsTr("Position · WGS-84 (raw GNSS datum)") }

	FormCard.FormCard {
		FormCard.FormTextDelegate {
			text: qsTr("Latitude")
			description: gnssctl.fix ? gnssctl.lat.toFixed(6) + "°" : "—"
		}
		FormCard.FormTextDelegate {
			text: qsTr("Longitude")
			description: gnssctl.fix ? gnssctl.lon.toFixed(6) + "°" : "—"
		}
		FormCard.FormTextDelegate {
			text: qsTr("Altitude")
			description: gnssctl.fix ? Math.round(gnssctl.alt) + " m" : "—"
		}
		FormCard.FormTextDelegate {
			text: qsTr("Satellites")
			description: gnssctl.fix ? gnssctl.sats : "—"
		}
		FormCard.FormTextDelegate {
			text: qsTr("Constellations")
			description: qsTr("GPS / GLONASS / BeiDou / Galileo receiver — the modem only reports GP-talker GGA + total sat count, so no per-system breakdown")
		}
		FormCard.FormTextDelegate {
			text: qsTr("Accuracy")
			description: gnssctl.fix && gnssctl.accuracy > 0
				? "±" + Math.round(gnssctl.accuracy) + " m" : "—"
		}
		FormCard.FormTextDelegate {
			text: qsTr("Updated")
			description: gnssctl.fix ? gnssctl.updated : "—"
		}
	}

	FormCard.FormHeader {
		title: qsTr("Position · GCJ-02 (China map apps)")
	}

	FormCard.FormCard {
		FormCard.FormTextDelegate {
			text: qsTr("Latitude")
			description: gnssctl.fix && page.gcj.inChina
				? page.gcj.lat.toFixed(6) + "°" : "—"
		}
		FormCard.FormTextDelegate {
			text: qsTr("Longitude")
			description: gnssctl.fix && page.gcj.inChina
				? page.gcj.lon.toFixed(6) + "°" : "—"
		}
		FormCard.FormTextDelegate {
			text: qsTr("Datum offset")
			description: !gnssctl.fix ? qsTr("no fix")
				: page.gcj.inChina
					? qsTr("China: WGS-84 + GCJ-02 offset applied")
					: qsTr("outside China: no offset, same as WGS-84")
		}
		FormCard.FormTextDelegate {
			text: qsTr("Heading")
			description: gnssctl.compassReady
				? Math.round(gnssctl.heading) + "° " + page.cardinal(gnssctl.heading)
				: qsTr("compass not ready")
		}
	}
}
