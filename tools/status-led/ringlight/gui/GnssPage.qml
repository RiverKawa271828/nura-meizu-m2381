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

	// ---- middle: compass with a level on the left and one below ---------
	// Both tubes are sized to the dial diameter and centred on it (user
	// 2026-12-01): the left tube spans the dial's height, the bottom tube
	// spans its width. Real accelerometer data — this page doubles as a
	// sensor test rig.
	Item {
		id: compassArea
		Layout.fillWidth: true
		Layout.preferredHeight: dial.height + compassArea.bottomH
			+ compassArea.gap * 2 + Kirigami.Units.gridUnit * 1.2

		readonly property real sideW: Kirigami.Units.gridUnit * 1.3
		readonly property real bottomH: Kirigami.Units.gridUnit * 1.3
		readonly property real gap: Kirigami.Units.smallSpacing
		readonly property real dialSize: Math.max(Kirigami.Units.gridUnit * 7,
			Math.min(width - sideW - gap,
				Kirigami.Units.gridUnit * 15 - bottomH - gap * 2
					- Kirigami.Units.gridUnit * 1.2))

		CompassDial {
			id: dial
			width: compassArea.dialSize
			height: width
			anchors.horizontalCenter: parent.horizontalCenter
			anchors.top: parent.top
			target: gnssctl.compassReady ? gnssctl.heading : 0
			velocity: gnssctl.headingVel
			available: gnssctl.compassReady
		}

		// left: pitch (front/back lean), as tall as the dial
		BubbleLevel {
			vertical: true
			width: compassArea.sideW
			height: dial.height
			anchors.right: dial.left
			anchors.rightMargin: compassArea.gap
			anchors.verticalCenter: dial.verticalCenter
			angle: gnssctl.pitch
		}
		Label {
			anchors.top: dial.bottom
			anchors.topMargin: compassArea.gap
			width: compassArea.sideW
			horizontalAlignment: Text.AlignHCenter
			text: gnssctl.pitch.toFixed(0) + "°"
			font.pixelSize: Kirigami.Units.gridUnit * 0.75
			opacity: 0.75
		}

		// bottom: roll (left/right lean), as wide as the dial
		BubbleLevel {
			width: dial.width
			height: compassArea.bottomH
			anchors.horizontalCenter: dial.horizontalCenter
			anchors.top: dial.bottom
			anchors.topMargin: compassArea.gap * 2 + Kirigami.Units.gridUnit * 1.2
			angle: gnssctl.roll
		}
		Label {
			anchors.top: dial.bottom
			anchors.topMargin: compassArea.gap
			anchors.horizontalCenter: dial.horizontalCenter
			text: qsTr("pitch %1° · roll %2°")
				.arg(gnssctl.pitch.toFixed(0)).arg(gnssctl.roll.toFixed(0))
			font.pixelSize: Kirigami.Units.gridUnit * 0.75
			opacity: 0.75
		}
	}

	Kirigami.InlineMessage {
		Layout.fillWidth: true
		Layout.topMargin: Kirigami.Units.smallSpacing
		visible: !gnssctl.compassReady
		type: Kirigami.MessageType.Information
		text: qsTr("Compass sensor not ready")
	}

	// calibration note only: the user removed the offset knob (2026-12-01,
	// the first version's raw sensor north was good enough) but the advice
	// on letting the sensor settle is worth keeping
	FormCard.FormHeader { title: qsTr("About the compass") }

	FormCard.FormCard {
		FormCard.FormSectionText {
			text: qsTr("This is the magnetometer heading the sensor hub reports. If it looks off by a constant amount, wave the phone in a figure-8 (or turn it once around all three axes) — that lets the sensor cancel its own magnetic bias. Keep it away from magnets, speakers and other phones while reading.")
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
