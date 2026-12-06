/* SPDX-License-Identifier: GPL-3.0-or-later */
/* main.cpp — Meizu20-Tools GUI shell: loads the QML UI and applies modes.
 * Arm and Lights-off are password-gated through `pkexec led-helper`
 * (polkit action org.meizu20.tools.led-control, auth_admin: prompts EVERY
 * time — user round 136 wants symmetric confirmation to avoid accidental
 * taps; systemd's manage-unit-files action can't be scoped per-unit, the
 * journal showed it both denied and password-prompting inconsistently).
 * The UI state only updates after the password succeeds, so every press
 * has visible feedback. Row-click preview stays password-free: transient
 * 10s, no state change (its unit restart is allowed by 50-ringlight.rules
 * for active local sessions). Armed state = unit enabled + mode file.
 *
 * GNSS/compass backend (r20) — no new privileged surface:
 *  - GPS switch: ModemManager Location.Setup over the system bus. Its
 *    polkit action org.freedesktop.ModemManager1.Location defaults to
 *    allow_active=yes, so the active session toggles it with no prompt —
 *    only the GPS bits move, 3GPP cell-id info is left alone.
 *  - Position: ModemManager's own Location property (gps-nmea entry),
 *    parsed here (GGA). NOT geoclue: this modem rejects the AGPS bits that
 *    geoclue asks for in the same Setup call ("Failed to receive operation
 *    mode indication"), so geoclue can never enable GPS itself, and Qt's
 *    geoclue2 plugin additionally failed with UnknownSourceError on this
 *    build. Reading MM's NMEA is the same data geoclue would read, with one
 *    moving part fewer — and we own the switch anyway.
 *  - Compass: our own heading from the raw MMC56x3x magnetometer plus the
 *    accelerometer (tilt-compensated). The SSC rotation vector was measured
 *    to be ~69 deg off on this port while the raw field matched reference
 *    phones, so the fused vector is NOT used. No IIO driver, no DT node,
 *    no iio-sensor-proxy patch.
 */
/* libssc/glib FIRST and inside extern "C": the libssc headers have no own
 * extern "C" guards (C++ would mangle ssc_sensor_compass_* and fail to
 * link), and glib's gdbusintrospection.h has a struct member literally
 * named "signals" which Qt's `signals` macro (Q_SIGNALS) would mangle if
 * the Qt headers were parsed first — include order is load bearing. */
extern "C" {
#include <libssc-sensor.h>
#include <libssc-sensor-accelerometer.h>
#include <libssc-sensor-magnetometer.h>
/* libqrtr/libqmi for the BeiDou piggyback below — same block, same reason */
#include <libqrtr-glib.h>
#include <libqmi-glib.h>
}
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QCoreApplication>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusReply>
#include <QDBusVariant>
#include <QDir>
#include <QFile>
#include <QProcess>
#include <QDateTime>
#include <QRegularExpression>
#include <QSettings>
#include <QTime>
#include <QObject>
#include <QTimer>
#include <QElapsedTimer>
#include <QNetworkInterface>
#include <QAbstractSocket>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonValue>
#include <QMap>
#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstdio>

static const QString MODE_PATH = QStringLiteral("/var/lib/ringlight/mode");
static const QString SENSOR_PATH = QStringLiteral("/var/lib/ringlight/sensor");
static const QString UNIT = QStringLiteral("ringlight-boot.service");
static const QString HELPER = QStringLiteral("/usr/lib/ringlight/led-helper");

static bool write_mode(const QString &mode) {
	QDir().mkpath(QStringLiteral("/var/lib/ringlight"));
	QFile f(MODE_PATH);
	if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate))
		return false;
	f.write((mode + QStringLiteral("\n")).toUtf8());
	return f.error() == QFileDevice::NoError;
}

class RingCtl : public QObject {
	Q_OBJECT
	Q_PROPERTY(QString bootMode MEMBER m_bootMode NOTIFY bootModeChanged)
	Q_PROPERTY(bool sensorOn MEMBER m_sensorOn NOTIFY sensorOnChanged)
public:
	using QObject::QObject;
	QString bootMode() const { return m_bootMode; }
	bool sensorOn() const { return m_sensorOn; }
	Q_INVOKABLE QString currentMode() const {
		QFile f(MODE_PATH);
		if (!f.open(QIODevice::ReadOnly))
			return QStringLiteral("off");
		QString s = QString::fromUtf8(f.readAll()).trimmed();
		return s.isEmpty() ? QStringLiteral("off") : s;
	}
	bool readSensor() const {
		QFile f(SENSOR_PATH);
		if (!f.open(QIODevice::ReadOnly))
			return false;
		return QString::fromUtf8(f.readAll()).trimmed() == QStringLiteral("on");
	}
	/* armed = unit enabled + file mode; anything else reads as "off" (the
	 * helper keeps the mode file on master-off since round 139, so this is
	 * purely unit state). QML calls this at startup, so no ringctl method
	 * runs at QML-load time (the old load-time binding threw TypeError:
	 * of null). Emits unconditionally: if any load-time binding was
	 * disturbed, this re-evaluates every checked binding on completion. */
	Q_INVOKABLE void refresh() {
		QProcess p;
		p.start(QStringLiteral("systemctl"), { QStringLiteral("is-enabled"), UNIT });
		p.waitForFinished(2000);
		QString state = QString::fromUtf8(p.readAllStandardOutput()).trimmed();
		m_bootMode = (state == QStringLiteral("enabled"))
			? currentMode() : QStringLiteral("off");
		m_sensorOn = readSensor();
		emit bootModeChanged();
		emit sensorOnChanged();
	}
	/* password-gated: arm the boot animation (enable + restart = plays now) */
	Q_INVOKABLE void select(const QString &mode) {
		run_helper({ QStringLiteral("arm"), mode }, [this, mode] {
			m_bootMode = mode;
			emit bootModeChanged();
		});
	}
	/* password-gated: master off (disable + stop both units, stays dark
	 * across boots; the mode file survives — re-arm via a mode switch) */
	Q_INVOKABLE void lightsOff() {
		run_helper({ QStringLiteral("off") }, [this] {
			m_bootMode = QStringLiteral("off");
			emit bootModeChanged();
		});
	}
	/* shake-trigger switch: NO privilege involved — the file is
	 * user-writable (tmpfiles), it only gates reaction to shakes */
	Q_INVOKABLE void sensorSet(bool on) {
		QDir().mkpath(QStringLiteral("/var/lib/ringlight"));
		QFile f(SENSOR_PATH);
		if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate))
			return;
		f.write((on ? QStringLiteral("on\n") : QStringLiteral("off\n")).toUtf8());
		if (f.error() == QFileDevice::NoError) {
			m_sensorOn = on;
			emit sensorOnChanged();
		}
	}
	Q_INVOKABLE void preview(const QString &mode) { /* 10s try, no state change */
		QString keep = currentMode(); /* preserve the FILE, not bootMode —
		 * master-off state must not clobber the armed-mode memory */
		if (!write_mode(mode))
			return;
		QProcess::startDetached(QStringLiteral("systemctl"),
			{ QStringLiteral("restart"), UNIT });
		QTimer::singleShot(11000, [keep] { write_mode(keep); });
	}
signals:
	void bootModeChanged();
	void sensorOnChanged();

private:
	void run_helper(const QStringList &args, const std::function<void()> &onOk) {
		if (m_pending) /* one dialog at a time */
			return;
		m_pending = true;
		auto *p = new QProcess(this);
		connect(p, &QProcess::finished, this,
			[this, p, onOk](int rc, QProcess::ExitStatus st) {
				m_pending = false;
				p->deleteLater();
				/* cancel / auth failure leaves the UI untouched */
				if (st == QProcess::NormalExit && rc == 0)
					onOk();
			});
		p->start(QStringLiteral("pkexec"), QStringList() << HELPER << args);
	}
	bool m_pending = false;
	QString m_bootMode = QStringLiteral("off");
	bool m_sensorOn = false;
};

/* ---------------------------------------------------------------------- */
/* GNSS/compass backend                                                    */
/* ---------------------------------------------------------------------- */

static const QString MM_SERVICE = QStringLiteral("org.freedesktop.ModemManager1");
static const QString MM_LOCATION_IFACE =
	QStringLiteral("org.freedesktop.ModemManager1.Modem.Location");
/* ModemManager MMModemLocationSource bits */
static const uint MM_SRC_3GPP = 1u << 0;
static const uint MM_SRC_GPS_RAW = 1u << 1;
static const uint MM_SRC_GPS_NMEA = 1u << 2;

/* NMEA GGA fields: 0=id 1=time 2=lat 3=N/S 4=lon 5=E/W 6=quality
 * 7=sats 8=hdop 9=altitude(M) — quality 0 = no fix (indoors: satellite
 * signals are blocked, not a bug; XTRA helps with ephemeris only). */
struct NmeaFix {
	bool valid = false;
	double lat = 0.0;
	double lon = 0.0;
	double alt = 0.0;
	double hdop = 0.0;
	int sats = 0;
};

static double nmea_deg(const QString &val, const QString &hemi) {
	bool ok = false;
	const double v = val.toDouble(&ok);
	if (!ok)
		return 0.0;
	const int deg = int(v / 100.0);
	const double min = v - deg * 100.0;
	double d = deg + min / 60.0;
	if (hemi == QLatin1String("S") || hemi == QLatin1String("W"))
		d = -d;
	return d;
}

static NmeaFix parse_nmea(const QString &nmea) {
	NmeaFix fix;
	static const QRegularExpression sep(QStringLiteral("\r\n|\n|\r"));
	const QStringList lines = nmea.split(sep, Qt::SkipEmptyParts);
	for (const QString &line : lines) {
		if (!line.startsWith(QLatin1Char('$')))
			continue;
		const QStringList f = line.mid(1).split(QLatin1Char(','));
		if (f.size() < 10 || !f.at(0).endsWith(QLatin1String("GGA")))
			continue;
		if (f.at(6).toInt() <= 0) { /* 0 = no fix */
			fix = NmeaFix();
			continue;
		}
		fix.valid = true;
		fix.lat = nmea_deg(f.at(2), f.at(3));
		fix.lon = nmea_deg(f.at(4), f.at(5));
		fix.sats = f.at(7).toInt();
		fix.hdop = f.at(8).toDouble();
		fix.alt = f.at(9).toDouble();
	}
	return fix;
}

/* Compass: raw magnetometer + accelerometer, both at 25 Hz. libssc is GLib
 * based and its sync helpers iterate the GLOBAL default main context, so a
 * worker thread deadlocks inside the synchronous open (r20 first attempt:
 * "worker start" then silence). Instead this runs on the GUI thread and an
 * 8ms QTimer pumps g_main_context_iteration(nullptr, FALSE) while the page
 * is open — the classic Qt/GLib bridge, and the only consumer of that
 * context in the process. Opening is retried every 3s because the SSC
 * session can lag (early boot / sensorspd restarts). */
class GnssCtl : public QObject {
	Q_OBJECT
	Q_PROPERTY(bool gpsOn MEMBER m_gpsOn NOTIFY gpsOnChanged)
	Q_PROPERTY(bool compassReady MEMBER m_compassReady NOTIFY compassReadyChanged)
	Q_PROPERTY(double heading MEMBER m_heading NOTIFY headingChanged)
	Q_PROPERTY(double rawHeading MEMBER m_rawHeading NOTIFY headingChanged)
	Q_PROPERTY(double headingVel MEMBER m_headingVel NOTIFY headingChanged)
	Q_PROPERTY(double pitch MEMBER m_pitch NOTIFY tiltChanged)
	Q_PROPERTY(double roll MEMBER m_roll NOTIFY tiltChanged)
	Q_PROPERTY(QString notice MEMBER m_notice NOTIFY noticeChanged)
	Q_PROPERTY(bool fix MEMBER m_fix NOTIFY posChanged)
	Q_PROPERTY(double lat MEMBER m_lat NOTIFY posChanged)
	Q_PROPERTY(double lon MEMBER m_lon NOTIFY posChanged)
	Q_PROPERTY(double alt MEMBER m_alt NOTIFY posChanged)
	Q_PROPERTY(double accuracy MEMBER m_accuracy NOTIFY posChanged)
	Q_PROPERTY(int sats MEMBER m_sats NOTIFY posChanged)
	Q_PROPERTY(QString updated MEMBER m_updated NOTIFY posChanged)
	Q_PROPERTY(QString constellations MEMBER m_constellations NOTIFY svChanged)
	Q_PROPERTY(bool svReady MEMBER m_svReady NOTIFY svChanged)
public:
	using QObject::QObject;
	/* called once from main(): load the persisted switch (default on) */
	void load_pref() {
		QSettings s;
		m_gpsOn = s.value(QStringLiteral("gps/enabled"), true).toBool();
		emit gpsOnChanged();
	}
	/* page opened: assert the GPS state against ModemManager in BOTH
	 * directions (geoclue cannot do it — see the file header), start the
	 * compass and the NMEA poller; page closed: release everything. */
	Q_INVOKABLE void pageOpened() {
		startCompass();
		m_modemPath = modemPath();
		applyGps(m_gpsOn);
		if (m_gpsOn)
			svStart();
		if (!m_poll) {
			m_poll = new QTimer(this);
			m_poll->setInterval(1000);
			connect(m_poll, &QTimer::timeout, this, &GnssCtl::pollPosition);
		}
		m_poll->start();
		pollPosition();
	}
	Q_INVOKABLE void pageClosed() {
		stopCompass();
		svStop();
		if (m_poll)
			m_poll->stop();
		clearFix();
		/* the page is the only GPS consumer: release the engine */
		if (m_gpsOn)
			applyGps(false);
	}
	Q_INVOKABLE void setGps(bool on) {
		m_gpsOn = on;
		QSettings s;
		s.setValue(QStringLiteral("gps/enabled"), on);
		emit gpsOnChanged();
		applyGps(on);
		if (on)
			svStart();
		else
			svStop();
		if (!on)
			clearFix();
		pollPosition();
	}
signals:
	void gpsOnChanged();
	void compassReadyChanged();
	void headingChanged();
	void tiltChanged();
	void noticeChanged();
	void posChanged();
	void svChanged();

private:
	void setNotice(const QString &text) {
		if (m_notice == text)
			return;
		m_notice = text;
		emit noticeChanged();
	}
	void clearFix() {
		if (!m_fix && m_lat == 0.0 && m_lon == 0.0)
			return;
		m_fix = false;
		m_lat = m_lon = m_alt = m_accuracy = 0.0;
		m_sats = 0;
		m_updated.clear();
		emit posChanged();
	}
	/* this ModemManager build has no Manager.GetDevices (1.25.95 temp
	 * patch set), so probe the standard object numbering instead */
	static QString modemPath() {
		QDBusConnection bus = QDBusConnection::systemBus();
		for (int i = 0; i < 4; i++) {
			const QString path =
				QStringLiteral("/org/freedesktop/ModemManager1/Modem/%1").arg(i);
			QDBusInterface props(MM_SERVICE, path,
				QStringLiteral("org.freedesktop.DBus.Properties"), bus);
			QDBusReply<QDBusVariant> r = props.call(QStringLiteral("Get"),
				MM_LOCATION_IFACE, QStringLiteral("Enabled"));
			if (r.isValid())
				return path;
		}
		return QString();
	}
	/* move only the GPS bits: 3GPP (cell-id) location stays as it was */
	void applyGps(bool on) {
		if (m_modemPath.isEmpty())
			m_modemPath = modemPath();
		if (m_modemPath.isEmpty()) {
			setNotice(tr("No modem found"));
			return;
		}
		QDBusConnection bus = QDBusConnection::systemBus();
		QDBusInterface props(MM_SERVICE, m_modemPath,
			QStringLiteral("org.freedesktop.DBus.Properties"), bus);
		QDBusReply<QDBusVariant> cur = props.call(QStringLiteral("Get"),
			MM_LOCATION_IFACE, QStringLiteral("Enabled"));
		uint mask = cur.isValid() ? cur.value().variant().toUInt() : MM_SRC_3GPP;
		const uint gpsBits = MM_SRC_GPS_RAW | MM_SRC_GPS_NMEA;
		const uint want = on ? (mask | gpsBits) : (mask & ~gpsBits);
		if (want == mask && on) {
			setNotice(tr("GPS on — a fix needs a view of the sky"));
			return;
		}
		QDBusInterface loc(MM_SERVICE, m_modemPath, MM_LOCATION_IFACE, bus);
		QDBusMessage r = loc.call(QStringLiteral("Setup"), want, want != 0);
		if (r.type() == QDBusMessage::ErrorMessage) {
			setNotice(tr("GPS switch failed: %1").arg(r.errorMessage()));
			return;
		}
		setNotice(on ? tr("GPS on — a fix needs a view of the sky")
			     : tr("GPS off (cell-id location untouched)"));
	}
	/* pull the gps-nmea entry out of MM's Location dictionary (a{uv});
	 * r48: ASYNC — the old synchronous Get ran on the GUI thread every
	 * second and could stall the compass render for the length of a
	 * bus round trip. GPS now never blocks the compass refresh loop. */
	void pollPosition() {
		if (!m_gpsOn) {
			clearFix();
			return;
		}
		if (m_modemPath.isEmpty())
			m_modemPath = modemPath();
		if (m_nmeaPending || m_modemPath.isEmpty())
			return;
		/* MM keeps the LAST NMEA in the property even after the engine
		 * stops producing (e.g. the last outdoor fix), so a fix only
		 * counts while the sentence is still changing: every live GGA
		 * carries a fresh time field. Measured cadence on this engine:
		 * the property advances every ~6 s (r47, three UTC samples),
		 * so the stale window must exceed two update periods — the old
		 * 3 s window killed a live fix half the time ("fix flashes and
		 * vanishes", first outdoor test 2026-12-06). 12 s still catches
		 * a dead engine (frozen sentence) within one page poll cycle
		 * past its second missed update. */
		QDBusMessage msg = QDBusMessage::createMethodCall(MM_SERVICE,
			m_modemPath,
			QStringLiteral("org.freedesktop.DBus.Properties"),
			QStringLiteral("Get"));
		msg << MM_LOCATION_IFACE << QStringLiteral("Location");
		m_nmeaPending = true;
		QDBusPendingCallWatcher *w = new QDBusPendingCallWatcher(
			QDBusConnection::systemBus().asyncCall(msg), this);
		connect(w, &QDBusPendingCallWatcher::finished, this,
			[this, w](QDBusPendingCallWatcher *self) {
			m_nmeaPending = false;
			QDBusPendingReply<QDBusVariant> reply = *self;
			self->deleteLater();
			if (!reply.isValid())
				return;
			handleNmea(reply.value().variant());
		});
	}
	void handleNmea(const QVariant &v) {
		QString nmea;
		if (v.canConvert<QDBusArgument>()) {
			const QDBusArgument arg = v.value<QDBusArgument>();
			arg.beginMap();
			while (!arg.atEnd()) {
				uint key = 0;
				QDBusVariant val;
				arg.beginMapEntry();
				arg >> key >> val;
				arg.endMapEntry();
				if (key == MM_SRC_GPS_NMEA)
					nmea = val.variant().toString();
			}
			arg.endMap();
		}
		const qint64 now = QDateTime::currentMSecsSinceEpoch();
		if (nmea != m_lastNmea) {
			m_lastNmea = nmea;
			m_lastNmeaChangeMs = now;
		}
		const bool fresh = !nmea.isEmpty() && (now - m_lastNmeaChangeMs) < 12000;
		const NmeaFix fix = fresh ? parse_nmea(nmea) : NmeaFix();
		if (!fix.valid) {
			clearFix();
			return;
		}
		m_fix = true;
		m_lat = fix.lat;
		m_lon = fix.lon;
		m_alt = fix.alt;
		/* HDOP is dimensionless; ~5 m UERE is the usual L1 GPS figure, so
		 * hdop*5 is a rough 1-sigma estimate, shown as "accuracy" */
		m_accuracy = fix.hdop * 5.0;
		m_sats = fix.sats;
		m_updated = QTime::currentTime().toString(QStringLiteral("HH:mm:ss"));
		emit posChanged();
	}
	/* angular velocity estimate (deg/s) between raw sensor samples: the
	 * render loop uses it as a feed-forward so the dial keeps moving at the
	 * real rate between samples instead of easing-and-stalling on each one
	 * (that "breathing" was the fast-rotation stutter) */
	static void track_velocity(GnssCtl *ctl, double h) {
		const qint64 now = QDateTime::currentMSecsSinceEpoch();
		if (ctl->m_lastSampleMs > 0) {
			const double dt = (now - ctl->m_lastSampleMs) / 1000.0;
			if (dt > 0.005 && dt < 0.4) {
				const double inst = angle_diff(h, ctl->m_lastHeading) / dt;
				ctl->m_headingVel = 0.65 * ctl->m_headingVel + 0.35 * inst;
			}
		}
		ctl->m_lastSampleMs = now;
		ctl->m_lastHeading = h;
	}
	/* angular velocity estimate (deg/s) between raw sensor samples: the
	 * render loop uses it as a feed-forward so the dial keeps turning at
	 * the real rate between samples instead of easing-and-stalling on each
	 * one (that "breathing" was the fast-rotation stutter) */
	static double angle_diff(double a, double b) {
		double d = std::fmod(a - b, 360.0);
		if (d > 180.0)
			d -= 360.0;
		if (d < -180.0)
			d += 360.0;
		return d;
	}
	static double angle_norm(double a) {
		a = std::fmod(a, 360.0);
		return a < 0.0 ? a + 360.0 : a;
	}
	/* ---- compass: our own, from raw magnetometer + accelerometer ------
	 * Measured 2026-12-01 (phone flat): raw-MMC56x3x tilt-compensated
	 * heading 93.6 deg vs the ADSP rotation-vector azimuth 24.5 deg, while
	 * two reference phones read 85 / 91 on the same heading — so the SSC
	 * rotation vector is the wrong source on this port (its magnetometer
	 * calibration does not take effect) and the raw magnetometer is right.
	 * Heading = atan2(-Bh.x, Bh.y), Bh = B projected onto the plane
	 * perpendicular to measured gravity (flat screen-up accel = (0,0,+9.8)
	 * on this device; that formula matched the reference phones). */
	static void compute_heading(GnssCtl *ctl) {
		const double an = sqrt(ctl->m_ax * ctl->m_ax + ctl->m_ay * ctl->m_ay
			+ ctl->m_az * ctl->m_az);
		if (an < 1.0)
			return; /* free fall / bad accel sample */
		const double gx = ctl->m_ax / an, gy = ctl->m_ay / an,
			gz = ctl->m_az / an;
		const double dot = ctl->m_mx * gx + ctl->m_my * gy + ctl->m_mz * gz;
		const double bx = ctl->m_mx - dot * gx;
		const double by = ctl->m_my - dot * gy;
		if (fabs(bx) < 1e-3 && fabs(by) < 1e-3)
			return;
		const double h = angle_norm(atan2(-bx, by) * 180.0 / M_PI);
		track_velocity(ctl, h);
		if (!ctl->m_haveHeading) {
			ctl->m_rawHeading = h;
			ctl->m_haveHeading = true;
		} else {
			/* 25 Hz stream: light low-pass is enough, the render loop
			 * covers the rest */
			ctl->m_rawHeading = angle_norm(ctl->m_rawHeading
				+ 0.35 * angle_diff(h, ctl->m_rawHeading));
		}
		ctl->m_heading = ctl->m_rawHeading;
		emit ctl->headingChanged();
	}
	static void on_mag_sample(SSCSensorMagnetometer *self, gfloat x, gfloat y,
		gfloat z, gpointer user_data) {
		(void) self;
		auto *ctl = static_cast<GnssCtl *>(user_data);
		ctl->m_mx = x;
		ctl->m_my = y;
		ctl->m_mz = z;
		ctl->m_haveMag = true;
		if (ctl->m_haveAccel)
			compute_heading(ctl);
	}
	static void on_acc_sample(SSCSensorAccelerometer *self, gfloat x, gfloat y,
		gfloat z, gpointer user_data) {
		(void) self;
		auto *ctl = static_cast<GnssCtl *>(user_data);
		ctl->m_ax = x;
		ctl->m_ay = y;
		ctl->m_az = z;
		ctl->m_haveAccel = true;
		/* tilt for the two spirit levels: roll = left/right lean,
		 * pitch = front/back lean; flat screen-up (0,0,+9.8) gives 0/0 */
		const double horiz = sqrt(ctl->m_ax * ctl->m_ax + ctl->m_az * ctl->m_az);
		ctl->m_roll = atan2(ctl->m_ax, ctl->m_az) * 180.0 / M_PI;
		ctl->m_pitch = atan2(-ctl->m_ay, horiz) * 180.0 / M_PI;
		emit ctl->tiltChanged();

		if (ctl->m_haveMag)
			compute_heading(ctl);
	}
	void tryOpenCompass() {
		if (m_ready)
			return;
		g_autoptr(GError) err = nullptr;
		m_magSensor = ssc_sensor_magnetometer_new_sync(nullptr, &err);
		if (!m_magSensor) {
			g_message("compass: no magnetometer: %s",
				err ? err->message : "?");
			g_clear_error(&err);
			return;
		}
		g_clear_error(&err);
		m_accelSensor = ssc_sensor_accelerometer_new_sync(nullptr, &err);
		if (!m_accelSensor) {
			g_message("compass: no accelerometer: %s",
				err ? err->message : "?");
			g_object_unref(m_magSensor);
			m_magSensor = nullptr;
			g_clear_error(&err);
			return;
		}
		g_clear_error(&err);
		g_signal_connect(m_magSensor, "measurement",
			G_CALLBACK(&GnssCtl::on_mag_sample), this);
		g_signal_connect(m_accelSensor, "measurement",
			G_CALLBACK(&GnssCtl::on_acc_sample), this);
		if (!ssc_sensor_magnetometer_open_sync(m_magSensor, nullptr, &err)
			|| !ssc_sensor_accelerometer_open_sync(m_accelSensor, nullptr,
				&err)) {
			g_message("compass: open failed: %s",
				err ? err->message : "?");
			g_clear_error(&err);
			return;
		}
		if (m_retry)
			m_retry->stop();
		g_message("compass: ready (mag+accel)");
		m_ready = true;
		m_compassReady = true;
		emit compassReadyChanged();
	}
	void startCompass() {
		if (m_pump)
			return;
		m_compassReady = false;
		emit compassReadyChanged();
		m_pump = new QTimer(this);
		m_pump->setInterval(8);
		connect(m_pump, &QTimer::timeout, this, [] {
			g_main_context_iteration(nullptr, FALSE);
		});
		m_pump->start();
		m_retry = new QTimer(this);
		m_retry->setInterval(3000);
		connect(m_retry, &QTimer::timeout, this, &GnssCtl::tryOpenCompass);
		m_retry->start();
		tryOpenCompass();
	}
	/* ---- BeiDou piggyback: QMI LOC GNSS SV info (r45, 2026-12-06) ----
	 * The modem's LOC engine is NMEA-less: only GP-talker GGA/RMC reach
	 * ModemManager, so per-constellation counts can only come from the
	 * raw QMI LOC "GNSS SV info" indication (msg id 0x25).  We open our
	 * own LOC client over QRTR (plain AF_QIPCRTR socket — no privileged
	 * node) and replay the GPS-round AFW-gate recipe: REGISTER_EVENTS
	 * with client string id "MHAL" (TLV 0x10) + client type AFW
	 * (TLV 0x11), then SET_OPERATION_MODE(MSB), then START — without the
	 * AFW identity START fails with QMI(46) GeneralError (measured
	 * 2026-11-30).  This session runs next to ModemManager's own LOC
	 * client (two sessions = stock shape); engine ownership stays with
	 * the GPS switch above (MM Location.Setup).  Constellation enum
	 * (QmiLocSystem): GPS=1 Galileo=2 SBAS=3 COMPASS=4(BeiDou)
	 * GLONASS=5.  Indoors the SV list is still reported with SNR 0.0
	 * (environment, not a bug). */
	void svStart() {
		if (m_svBusy || m_locClient)
			return;
		m_svBusy = true;
		qrtr_bus_new(2000, nullptr, sv_qrtr_bus_done, this);
	}
	void svStop() {
		if (!m_locClient) {
			if (m_svBusy)
				m_svAbort = true; /* early chain still running */
			return;
		}
		m_svBusy = true;
		auto *input = qmi_message_loc_stop_input_new();
		qmi_message_loc_stop_input_set_session_id(input, 1, nullptr);
		qmi_client_loc_stop(m_locClient, input, 5000, nullptr,
			sv_stop_done, this);
		qmi_message_loc_stop_input_unref(input);
	}
	/* abort path: every pending callback checks m_svAbort after its op
	 * completed and tears the remaining objects down (ops are done by
	 * then, so unreffing the chain is safe) */
	void svAbortCleanup() {
		g_object_unref(m_qmiDev);
		m_qmiDev = nullptr;
		g_object_unref(m_qrtrBus);
		m_qrtrBus = nullptr;
		m_svBusy = false;
		m_svAbort = false;
	}
	static void sv_qrtr_bus_done(GObject *src, GAsyncResult *res,
				     gpointer ud) {
		(void) src;
		auto *ctl = static_cast<GnssCtl *>(ud);
		g_autoptr(GError) err = nullptr;
		ctl->m_qrtrBus = qrtr_bus_new_finish(res, &err);
		ctl->m_svBusy = false;
		if (ctl->m_svAbort) {
			ctl->svAbortCleanup();
			return;
		}
		if (!ctl->m_qrtrBus) {
			g_message("svinfo: qrtr bus failed: %s",
				err ? err->message : "?");
			return;
		}
		QrtrNode *node = nullptr;
		for (GList *n = qrtr_bus_get_nodes(ctl->m_qrtrBus); n; n = n->next) {
			QrtrNode *nd = QRTR_NODE(n->data);
			for (GList *s = qrtr_node_get_service_info_list(nd);
			     s; s = s->next) {
				if (qrtr_node_service_info_get_service(
					    (QrtrNodeServiceInfo *)s->data)
				    == QMI_SERVICE_LOC) {
					node = nd;
					break;
				}
			}
			if (node)
				break;
		}
		if (!node) {
			g_message("svinfo: no LOC service on the QRTR bus");
			return;
		}
		ctl->m_svBusy = true;
		qmi_device_new_from_node(node, nullptr, sv_dev_done, ctl);
	}
	static void sv_dev_done(GObject *src, GAsyncResult *res, gpointer ud) {
		(void) src;
		auto *ctl = static_cast<GnssCtl *>(ud);
		g_autoptr(GError) err = nullptr;
		ctl->m_qmiDev = qmi_device_new_from_node_finish(res, &err);
		ctl->m_svBusy = false;
		if (ctl->m_svAbort) {
			ctl->svAbortCleanup();
			return;
		}
		if (!ctl->m_qmiDev) {
			g_message("svinfo: qmi device failed: %s",
				err ? err->message : "?");
			return;
		}
		ctl->m_svBusy = true;
		/* QRTR devices must be "opened" before allocate_client (the CTL
		 * CID allocation needs it; measured: "Device must be open to
		 * send commands" without it). No transport flags needed. */
		qmi_device_open(ctl->m_qmiDev, QMI_DEVICE_OPEN_FLAGS_NONE,
			10000, nullptr, sv_open_done, ctl);
	}
	static void sv_open_done(GObject *src, GAsyncResult *res,
				 gpointer ud) {
		auto *ctl = static_cast<GnssCtl *>(ud);
		g_autoptr(GError) err = nullptr;
		gboolean ok = qmi_device_open_finish(QMI_DEVICE(src), res,
			&err);
		ctl->m_svBusy = false;
		if (!ok) {
			if (ctl->m_svAbort) {
				ctl->svAbortCleanup();
				return;
			}
			g_message("svinfo: device open failed: %s",
				err ? err->message : "?");
			return;
		}
		ctl->m_svBusy = true;
		qmi_device_allocate_client(ctl->m_qmiDev, QMI_SERVICE_LOC,
			QMI_CID_NONE, 10000, nullptr, sv_client_done, ctl);
	}
	static void sv_client_done(GObject *src, GAsyncResult *res,
				   gpointer ud) {
		auto *ctl = static_cast<GnssCtl *>(ud);
		g_autoptr(GError) err = nullptr;
		QmiClient *client = qmi_device_allocate_client_finish(
			QMI_DEVICE(src), res, &err);
		ctl->m_svBusy = false;
		if (!client) {
			if (ctl->m_svAbort) {
				ctl->svAbortCleanup();
				return;
			}
			g_message("svinfo: LOC client failed: %s",
				err ? err->message : "?");
			return;
		}
		ctl->m_locClient = QMI_CLIENT_LOC(client);
		if (ctl->m_svAbort) { /* stop raced the chain: teardown now */
			g_object_unref(ctl->m_locClient);
			ctl->m_locClient = nullptr;
			ctl->svAbortCleanup();
			return;
		}
		ctl->m_svSigId = g_signal_connect(ctl->m_locClient,
			"gnss-sv-info", G_CALLBACK(&GnssCtl::on_sv_info), ctl);
		/* the GPS-round AFW gate: identity TLVs in REGISTER_EVENTS */
		auto *input = qmi_message_loc_register_events_input_new();
		qmi_message_loc_register_events_input_set_event_registration_mask(
			input,
			(QmiLocEventRegistrationFlag)(
				QMI_LOC_EVENT_REGISTRATION_FLAG_POSITION_REPORT |
				QMI_LOC_EVENT_REGISTRATION_FLAG_GNSS_SATELLITE_INFO),
			nullptr);
		qmi_message_loc_register_events_input_set_client_string_id(
			input, "MHAL", nullptr);
		qmi_message_loc_register_events_input_set_client_type(
			input, QMI_LOC_CLIENT_TYPE_AFW, nullptr);
		ctl->m_svBusy = true;
		qmi_client_loc_register_events(ctl->m_locClient, input, 10000,
			nullptr, sv_reg_done, ctl);
		qmi_message_loc_register_events_input_unref(input);
	}
	static void sv_reg_done(GObject *src, GAsyncResult *res, gpointer ud) {
		auto *client = QMI_CLIENT_LOC(src);
		auto *ctl = static_cast<GnssCtl *>(ud);
		g_autoptr(GError) err = nullptr;
		gboolean ok = FALSE;
		auto *out = qmi_client_loc_register_events_finish(client,
			res, &err);
		if (out) {
			ok = qmi_message_loc_register_events_output_get_result(
				out, &err);
			qmi_message_loc_register_events_output_unref(out);
		}
		ctl->m_svBusy = false;
		if (!ok) {
			g_message("svinfo: register events failed: %s",
				err ? err->message : "?");
			return;
		}
		auto *input = qmi_message_loc_set_operation_mode_input_new();
		qmi_message_loc_set_operation_mode_input_set_operation_mode(
			input, QMI_LOC_OPERATION_MODE_MSB, nullptr);
		ctl->m_svBusy = true;
		qmi_client_loc_set_operation_mode(client, input, 10000,
			nullptr, sv_opmode_done, ctl);
		qmi_message_loc_set_operation_mode_input_unref(input);
	}
	static void sv_opmode_done(GObject *src, GAsyncResult *res,
				   gpointer ud) {
		auto *client = QMI_CLIENT_LOC(src);
		auto *ctl = static_cast<GnssCtl *>(ud);
		g_autoptr(GError) err = nullptr;
		gboolean ok = FALSE;
		auto *out = qmi_client_loc_set_operation_mode_finish(client,
			res, &err);
		if (out) {
			ok = qmi_message_loc_set_operation_mode_output_get_result(
				out, &err);
			qmi_message_loc_set_operation_mode_output_unref(out);
		}
		ctl->m_svBusy = false;
		if (!ok) {
			g_message("svinfo: set operation mode failed: %s",
				err ? err->message : "?");
			return;
		}
		auto *input = qmi_message_loc_start_input_new();
		qmi_message_loc_start_input_set_session_id(input, 1, nullptr);
		qmi_message_loc_start_input_set_intermediate_report_state(
			input, QMI_LOC_INTERMEDIATE_REPORT_STATE_DISABLE,
			nullptr);
		qmi_message_loc_start_input_set_minimum_interval_between_position_reports(
			input, 1000, nullptr);
		qmi_message_loc_start_input_set_fix_recurrence_type(
			input, QMI_LOC_FIX_RECURRENCE_TYPE_REQUEST_PERIODIC_FIXES,
			nullptr);
		ctl->m_svBusy = true;
		qmi_client_loc_start(client, input, 10000, nullptr,
			sv_start_done, ctl);
		qmi_message_loc_start_input_unref(input);
	}
	static void sv_start_done(GObject *src, GAsyncResult *res,
				  gpointer ud) {
		auto *client = QMI_CLIENT_LOC(src);
		auto *ctl = static_cast<GnssCtl *>(ud);
		g_autoptr(GError) err = nullptr;
		gboolean ok = FALSE;
		auto *out = qmi_client_loc_start_finish(client, res, &err);
		if (out) {
			ok = qmi_message_loc_start_output_get_result(out, &err);
			qmi_message_loc_start_output_unref(out);
		}
		ctl->m_svBusy = false;
		if (ctl->m_svAbort) {
			ctl->svStop();
			return;
		}
		g_message("svinfo: session start %s",
			ok ? "ok" : err ? err->message : "failed");
	}
	static void sv_stop_done(GObject *src, GAsyncResult *res,
				 gpointer ud) {
		auto *client = QMI_CLIENT_LOC(src);
		auto *ctl = static_cast<GnssCtl *>(ud);
		g_autoptr(GError) err = nullptr;
		auto *out = qmi_client_loc_stop_finish(client, res, &err);
		if (out) {
			qmi_message_loc_stop_output_unref(out);
		}
		if (ctl->m_svSigId) {
			g_signal_handler_disconnect(ctl->m_locClient,
				ctl->m_svSigId);
			ctl->m_svSigId = 0;
		}
		g_object_unref(ctl->m_locClient);
		ctl->m_locClient = nullptr;
		ctl->m_svBusy = true;
		qmi_device_release_client(ctl->m_qmiDev, QMI_CLIENT(client),
			QMI_DEVICE_RELEASE_CLIENT_FLAGS_RELEASE_CID, 5000,
			nullptr, sv_release_done, ctl);
	}
	static void sv_release_done(GObject *src, GAsyncResult *res,
				    gpointer ud) {
		(void) src;
		auto *ctl = static_cast<GnssCtl *>(ud);
		g_autoptr(GError) err = nullptr;
		qmi_device_release_client_finish(ctl->m_qmiDev, res, &err);
		g_object_unref(ctl->m_qmiDev);
		ctl->m_qmiDev = nullptr;
		g_object_unref(ctl->m_qrtrBus);
		ctl->m_qrtrBus = nullptr;
		ctl->m_svBusy = false;
		ctl->m_svAbort = false;
		ctl->m_svReady = false;
		ctl->m_constellations.clear();
		emit ctl->svChanged();
	}
	/* one SV report per second while the engine runs: fold into a short
	 * per-constellation summary.  valid_information gates which fields
	 * carry real data; SNR 0.0 everywhere is the indoor signature. */
	static void on_sv_info(QmiClientLoc *client,
		QmiIndicationLocGnssSvInfoOutput *out, gpointer ud) {
		(void) client;
		auto *ctl = static_cast<GnssCtl *>(ud);
		GArray *list = nullptr;
		if (!qmi_indication_loc_gnss_sv_info_output_get_list(out,
			&list, nullptr))
			return;
		int gps = 0, glo = 0, bds = 0, gal = 0, sbas = 0, other = 0;
		float maxSnr = 0.0f;
		for (guint i = 0; i < list->len; i++) {
			const auto *e = &g_array_index(list,
				QmiIndicationLocGnssSvInfoOutputListElement, i);
			switch (e->system) {
			case QMI_LOC_SYSTEM_GPS: gps++; break;
			case QMI_LOC_SYSTEM_GLONASS: glo++; break;
			case QMI_LOC_SYSTEM_COMPASS: bds++; break;
			case QMI_LOC_SYSTEM_GALILEO: gal++; break;
			case QMI_LOC_SYSTEM_SBAS: sbas++; break;
			default: other++; break;
			}
			if (e->signal_to_noise_ratio_bhz > maxSnr)
				maxSnr = e->signal_to_noise_ratio_bhz;
		}
		QStringList parts;
		if (gps)
			parts << QStringLiteral("GPS %1").arg(gps);
		if (glo)
			parts << QStringLiteral("GLONASS %1").arg(glo);
		if (bds)
			parts << QStringLiteral("BeiDou %1").arg(bds);
		if (gal)
			parts << QStringLiteral("Galileo %1").arg(gal);
		if (sbas)
			parts << QStringLiteral("SBAS %1").arg(sbas);
		if (other)
			parts << QStringLiteral("+%1").arg(other);
		if (parts.isEmpty()) {
			ctl->m_constellations =
				QStringLiteral("no satellites in view");
		} else {
			QString s = parts.join(QStringLiteral(" · "));
			if (maxSnr > 0.0f)
				s += QStringLiteral(" · max %1 dBHz")
					.arg((int)maxSnr);
			else
				s += QStringLiteral(" · SNR 0 (indoors)");
			ctl->m_constellations = s;
		}
		ctl->m_svReady = true;
		emit ctl->svChanged();
	}
	void stopCompass() {
		if (m_retry) {
			m_retry->stop();
			m_retry->deleteLater();
			m_retry = nullptr;
		}
		if (m_accelSensor) {
			ssc_sensor_accelerometer_close_sync(m_accelSensor, nullptr, nullptr);
			g_object_unref(m_accelSensor);
			m_accelSensor = nullptr;
		}
		if (m_magSensor) {
			ssc_sensor_magnetometer_close_sync(m_magSensor, nullptr, nullptr);
			g_object_unref(m_magSensor);
			m_magSensor = nullptr;
		}
		if (m_pump) {
			m_pump->stop();
			m_pump->deleteLater();
			m_pump = nullptr;
		}
		if (m_compassReady) {
			m_compassReady = false;
			emit compassReadyChanged();
		}
		m_haveHeading = false;
		m_haveMag = false;
		m_haveAccel = false;
		m_ready = false;
		m_headingVel = 0.0;
		m_lastSampleMs = 0;
	}

	bool m_gpsOn = true;
	bool m_compassReady = false;
	double m_heading = 0.0;      /* smoothed, offset applied */
	double m_rawHeading = 0.0;   /* smoothed tilt-compensated heading */
	double m_headingVel = 0.0;   /* deg/s, low-passed */
	double m_pitch = 0.0, m_roll = 0.0;  /* deg, from accel (spirit levels) */
	qint64 m_lastSampleMs = 0;
	double m_lastHeading = 0.0;
	bool m_haveHeading = false;
	bool m_haveMag = false;
	bool m_haveAccel = false;
	bool m_ready = false;
	double m_mx = 0.0, m_my = 0.0, m_mz = 0.0;   /* last field, uT */
	double m_ax = 0.0, m_ay = 0.0, m_az = 0.0;   /* last gravity, m/s2 */
	SSCSensorMagnetometer *m_magSensor = nullptr;
	SSCSensorAccelerometer *m_accelSensor = nullptr;
	QString m_notice;
	bool m_fix = false;
	double m_lat = 0.0;
	double m_lon = 0.0;
	double m_alt = 0.0;
	double m_accuracy = 0.0;
	int m_sats = 0;
	QString m_updated;
	QString m_modemPath;
	QString m_lastNmea;
	bool m_nmeaPending = false;
	qint64 m_lastNmeaChangeMs = 0;
	QTimer *m_poll = nullptr;
	QTimer *m_pump = nullptr;      /* GLib context pump */
	QTimer *m_retry = nullptr;     /* SSC open retry */
	/* BeiDou piggyback (QMI LOC SV info) */
	QrtrBus *m_qrtrBus = nullptr;
	QmiDevice *m_qmiDev = nullptr;
	QmiClientLoc *m_locClient = nullptr;
	gulong m_svSigId = 0;
	QString m_constellations;
	bool m_svReady = false;
	bool m_svBusy = false;
	bool m_svAbort = false;
};

/* Network details page data source (r35, 2026-12-01).  Read-only view of the
 * kernel's view of the network: QNetworkInterface for names/flags/addresses,
 * /sys/class/net/<if>/operstate for the link state, `ip -4 route show
 * default` for the gateway and /etc/resolv.conf for DNS.  2 s poll; no
 * privileges, no external calls.  Interfaces without an address are skipped
 * (the device has dozens of dormant rmnet netdevs). */
class NetCtl : public QObject {
	Q_OBJECT
	Q_PROPERTY(QVariantList interfaces MEMBER m_interfaces NOTIFY changed)
	Q_PROPERTY(QString defaultRoute MEMBER m_defaultRoute NOTIFY changed)
	Q_PROPERTY(QString dns MEMBER m_dns NOTIFY changed)
	Q_PROPERTY(QString updated MEMBER m_updated NOTIFY changed)
public:
	explicit NetCtl(QObject *parent = nullptr) : QObject(parent) {
		m_timer = new QTimer(this);
		connect(m_timer, &QTimer::timeout, this, &NetCtl::refresh);
		m_timer->start(2000);
		refresh();
	}

	Q_INVOKABLE void refresh() {
		/* QNetworkInterface returned 0 interfaces and `ip -j` JSON came back
		 * empty inside the app (2026-12-01) while `ip route` worked, so use
		 * the plain -o text output on the same QProcess path. */
		auto run = [](const QStringList &args) -> QByteArray {
			QProcess p;
			p.start(QStringLiteral("ip"), args);
			if (!p.waitForFinished(3000))
				return {};
			return p.readAllStandardOutput();
		};
		const QByteArray addrOut = run({QStringLiteral("-o"), QStringLiteral("addr"),
						QStringLiteral("show")});
		const QByteArray linkOut = run({QStringLiteral("-o"), QStringLiteral("link"),
						QStringLiteral("show")});

		QMap<QString, QVariantMap> byName;
		QStringList order;
		auto ensure = [&](const QString &name) {
			if (!byName.contains(name)) {
				QVariantMap m;
				m.insert(QStringLiteral("name"), name);
				m.insert(QStringLiteral("state"), QString());
				m.insert(QStringLiteral("ipv4"), QString());
				m.insert(QStringLiteral("ipv6"), QString());
				m.insert(QStringLiteral("mac"), QString());
				byName.insert(name, m);
				order << name;
			}
			return byName.value(name);
		};

		const QRegularExpression linkRe(QStringLiteral(
			"^\\d+:\\s+([^:]+):\\s+<([^>]*)>.*?state\\s+(\\S+)"));
		const QRegularExpression macRe(QStringLiteral("link/ether\\s+([0-9a-fA-F:]{17})"));
		for (const QByteArray &line : linkOut.split('\n')) {
			const QString l = QString::fromLatin1(line);
			const QRegularExpressionMatch m = linkRe.match(l);
			if (!m.hasMatch())
				continue;
			QString name = m.captured(1).trimmed();
			/* "qmapmux0.0@rmnet_ipa0" -> "qmapmux0.0" (addr lines use the
			 * bare name). */
			if (name.contains('@'))
				name = name.left(name.indexOf('@'));
			if (m.captured(2).contains(QStringLiteral("LOOPBACK")))
				continue;
			QString st = m.captured(3);
			if (st == QStringLiteral("UNKNOWN")
			    && m.captured(2).contains(QStringLiteral("UP")))
				st = QStringLiteral("up");
			QVariantMap e = ensure(name);
			e.insert(QStringLiteral("state"), st);
			const QString mac = macRe.match(l).captured(1);
			if (!mac.isEmpty())
				e.insert(QStringLiteral("mac"), mac);
			byName[name] = e;
		}

		const QRegularExpression addrRe(QStringLiteral(
			"^\\d+:\\s+(\\S+)\\s+(inet6?)\\s+(\\S+)/(\\d+)(.*)$"));
		const QRegularExpression scopeRe(QStringLiteral("scope\\s+(\\S+)"));
		for (const QByteArray &line : addrOut.split('\n')) {
			const QString l = QString::fromLatin1(line);
			const QRegularExpressionMatch m = addrRe.match(l);
			if (!m.hasMatch())
				continue;
			const QString name = m.captured(1);
			if (name == QStringLiteral("lo"))
				continue;
			const QString fam = m.captured(2);
			const QString addr = m.captured(3) + "/" + m.captured(4);
			const QString scope = scopeRe.match(m.captured(5)).captured(1);
			QVariantMap e = ensure(name);
			if (fam == QStringLiteral("inet")
			    && e.value(QStringLiteral("ipv4")).toString().isEmpty())
				e.insert(QStringLiteral("ipv4"), addr);
			else if (fam == QStringLiteral("inet6")
				 && scope == QStringLiteral("global")
				 && e.value(QStringLiteral("ipv6")).toString().isEmpty())
				e.insert(QStringLiteral("ipv6"), addr);
			byName[name] = e;
		}

		QVariantList list;
		for (const QString &name : order) {
			QVariantMap e = byName.value(name);
			/* Prefer the operational state from sysfs (link state is admin). */
			QFile op(QStringLiteral("/sys/class/net/") + name + QStringLiteral("/operstate"));
			if (op.open(QIODevice::ReadOnly)) {
				const QString o = QString::fromLatin1(op.readAll()).trimmed();
				/* "unknown"/"dormant" is normal for virtual netdevs; keep the
				 * admin link state (UP/DOWN) we parsed from `ip -o link`. */
				if (o == QStringLiteral("up") || o == QStringLiteral("down"))
					e.insert(QStringLiteral("state"), o);
			}
			if (e.value(QStringLiteral("ipv4")).toString().isEmpty()
			    && e.value(QStringLiteral("ipv6")).toString().isEmpty())
				continue;
			list.append(e);
		}
		std::sort(list.begin(), list.end(),
			  [](const QVariant &a, const QVariant &b) {
				  const QString an = a.toMap().value(QStringLiteral("name")).toString();
				  const QString bn = b.toMap().value(QStringLiteral("name")).toString();
				  auto rank = [](const QString &n) {
					  if (n.startsWith(QStringLiteral("wlan"))) return 0;
					  if (n.startsWith(QStringLiteral("usb"))) return 1;
					  if (n.startsWith(QStringLiteral("qmapmux"))
					      || n.startsWith(QStringLiteral("rmnet"))
					      || n.startsWith(QStringLiteral("wwan"))) return 2;
					  return 3;
				  };
				  const int ar = rank(an), br = rank(bn);
				  return ar != br ? ar < br : an < bn;
			  });

		QProcess route;
		route.start(QStringLiteral("ip"),
			    {QStringLiteral("-4"), QStringLiteral("route"),
			     QStringLiteral("show"), QStringLiteral("default")});
		route.waitForFinished(500);
		m_defaultRoute = QString::fromLatin1(route.readAllStandardOutput()).trimmed();

		QStringList dns;
		QFile rr(QStringLiteral("/etc/resolv.conf"));
		if (rr.open(QIODevice::ReadOnly)) {
			const QList<QByteArray> lines = rr.readAll().split('\n');
			for (const QByteArray &line : lines) {
				const QByteArray t = line.trimmed();
				if (t.startsWith("nameserver ")) {
					dns << QString::fromLatin1(t.mid(11)).trimmed();
					if (dns.size() >= 3)
						break;
				}
			}
		}
		m_dns = dns.join(QStringLiteral(", "));
		m_updated = QTime::currentTime().toString(QStringLiteral("HH:mm:ss"));
		m_interfaces = list;
		emit changed();
	}

signals:
	void changed();

private:
	QVariantList m_interfaces;
	QString m_defaultRoute;
	QString m_dns;
	QString m_updated;
	QTimer *m_timer = nullptr;
};

int main(int argc, char **argv) {
	QGuiApplication app(argc, argv);
	/* Headless diagnostic for the Network page: prints exactly what NetCtl
	 * would hand to QML (interfaces + route + DNS) and exits. */
	if (argc > 1 && QString::fromLocal8Bit(argv[1]) == QStringLiteral("--dump-net")) {
		auto timed = [](const QStringList &args) {
			QElapsedTimer et; et.start();
			QProcess p; p.start(QStringLiteral("ip"), args);
			const bool ok = p.waitForFinished(5000);
			const QByteArray out = p.readAllStandardOutput();
			fprintf(stderr, "probe %s: ok=%d rc=%d ms=%lld len=%d\n",
				qPrintable(args.join(' ')), ok, p.exitCode(),
				(long long)et.elapsed(), (int)out.size());
		};
		timed({QStringLiteral("-o"), QStringLiteral("addr"), QStringLiteral("show")});
		timed({QStringLiteral("-o"), QStringLiteral("link"), QStringLiteral("show")});
		fprintf(stderr, "PATH=%s\n", qPrintable(qEnvironmentVariable("PATH")));
		NetCtl n;
		const QVariantList l = n.property("interfaces").toList();
		fprintf(stderr, "NetCtl dump: %d interfaces\n", (int)l.size());
		for (const QVariant &v : l) {
			const QVariantMap m = v.toMap();
			fprintf(stderr, "  %s [%s] ipv4=%s ipv6=%s mac=%s\n",
				qPrintable(m.value(QStringLiteral("name")).toString()),
				qPrintable(m.value(QStringLiteral("state")).toString()),
				qPrintable(m.value(QStringLiteral("ipv4")).toString()),
				qPrintable(m.value(QStringLiteral("ipv6")).toString()),
				qPrintable(m.value(QStringLiteral("mac")).toString()));
		}
		fprintf(stderr, "route=%s\ndns=%s\n",
			qPrintable(n.property("defaultRoute").toString()),
			qPrintable(n.property("dns").toString()));
		return 0;
	}
	QCoreApplication::setOrganizationName(QStringLiteral("meizu20"));
	QCoreApplication::setApplicationName(QStringLiteral("meizu20-tools"));
	QQmlApplicationEngine engine;
	RingCtl ctl;
	GnssCtl gnss;
	NetCtl net;
	ctl.refresh();
	gnss.load_pref();
	engine.rootContext()->setContextProperty(QStringLiteral("ringctl"), &ctl);
	engine.rootContext()->setContextProperty(QStringLiteral("gnssctl"), &gnss);
	engine.rootContext()->setContextProperty(QStringLiteral("netctl"), &net);
	engine.load(QStringLiteral("/usr/share/ringlight/Main.qml"));
	if (engine.rootObjects().isEmpty())
		return 1;
	return app.exec();
}
#include "main.moc"
