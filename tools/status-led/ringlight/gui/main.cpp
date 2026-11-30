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
 *  - Compass: libssc's rotation-vector sensor ("rotv"), which the ADSP
 *    sensor stack already fuses from accel+gyro+magnetometer. No IIO
 *    driver, no DT node, no iio-sensor-proxy patch.
 */
/* libssc/glib FIRST and inside extern "C": the libssc headers have no own
 * extern "C" guards (C++ would mangle ssc_sensor_compass_* and fail to
 * link), and glib's gdbusintrospection.h has a struct member literally
 * named "signals" which Qt's `signals` macro (Q_SIGNALS) would mangle if
 * the Qt headers were parsed first — include order is load bearing. */
extern "C" {
#include <libssc-sensor.h>
#include <libssc-sensor-compass.h>
#include <libssc-sensor-magnetometer.h>
}
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QCoreApplication>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMessage>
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
#include <atomic>
#include <cmath>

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

/* Compass: libssc's rotation-vector sensor ("rotv") = the heading the ADSP
 * sensor stack already fuses from accel+gyro+magnetometer. libssc is GLib
 * based and its sync helpers iterate the GLOBAL default main context, so a
 * worker thread deadlocks inside the synchronous open (r20 first attempt:
 * "worker start" then silence). Instead this runs on the GUI thread and a
 * 30ms QTimer pumps g_main_context_iteration(nullptr, FALSE) while the page
 * is open — the classic Qt/GLib bridge, and the only consumer of that
 * context in the process. Opening is retried every 3s because the SSC
 * session can lag (early boot / sensorspd restarts). */
class GnssCtl : public QObject {
	Q_OBJECT
	Q_PROPERTY(bool gpsOn MEMBER m_gpsOn NOTIFY gpsOnChanged)
	Q_PROPERTY(bool compassReady MEMBER m_compassReady NOTIFY compassReadyChanged)
	Q_PROPERTY(double heading MEMBER m_heading NOTIFY headingChanged)
	Q_PROPERTY(double headingOffset MEMBER m_headingOffset NOTIFY headingOffsetChanged)
	Q_PROPERTY(double rawHeading MEMBER m_rawHeading NOTIFY headingChanged)
	Q_PROPERTY(QString notice MEMBER m_notice NOTIFY noticeChanged)
	Q_PROPERTY(bool fix MEMBER m_fix NOTIFY posChanged)
	Q_PROPERTY(double lat MEMBER m_lat NOTIFY posChanged)
	Q_PROPERTY(double lon MEMBER m_lon NOTIFY posChanged)
	Q_PROPERTY(double alt MEMBER m_alt NOTIFY posChanged)
	Q_PROPERTY(double accuracy MEMBER m_accuracy NOTIFY posChanged)
	Q_PROPERTY(int sats MEMBER m_sats NOTIFY posChanged)
	Q_PROPERTY(QString updated MEMBER m_updated NOTIFY posChanged)
public:
	using QObject::QObject;
	/* called once from main(): load the persisted switch (default on) */
	void load_pref() {
		QSettings s;
		m_gpsOn = s.value(QStringLiteral("gps/enabled"), true).toBool();
		m_headingOffset = s.value(QStringLiteral("compass/offset"), 0.0).toDouble();
		emit gpsOnChanged();
		emit headingOffsetChanged();
	}
	/* page opened: assert the GPS state against ModemManager in BOTH
	 * directions (geoclue cannot do it — see the file header), start the
	 * compass and the NMEA poller; page closed: release everything. */
	Q_INVOKABLE void pageOpened() {
		startCompass();
		m_modemPath = modemPath();
		applyGps(m_gpsOn);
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
		if (m_poll)
			m_poll->stop();
		clearFix();
		/* the page is the only GPS consumer: release the engine */
		if (m_gpsOn)
			applyGps(false);
	}
	/* user calibration: point the phone at a known north and pin the
	 * offset. Needed because the ADSP azimuth is magnetic-north relative
	 * and carries whatever mount/calibration bias this unit has (the
	 * user's other phone read 14 deg off from us, 2026-12-01). */
	Q_INVOKABLE void setNorth() {
		m_headingOffset = angle_norm(-m_rawHeading);
		QSettings s;
		s.setValue(QStringLiteral("compass/offset"), m_headingOffset);
		emit headingOffsetChanged();
		m_heading = angle_norm(m_rawHeading + m_headingOffset);
		emit headingChanged();
	}
	Q_INVOKABLE void setHeadingOffset(double deg) {
		m_headingOffset = angle_norm(deg);
		QSettings s;
		s.setValue(QStringLiteral("compass/offset"), m_headingOffset);
		emit headingOffsetChanged();
		m_heading = angle_norm(m_rawHeading + m_headingOffset);
		emit headingChanged();
	}
	Q_INVOKABLE void resetNorth() {
		m_headingOffset = 0.0;
		QSettings s;
		s.remove(QStringLiteral("compass/offset"));
		emit headingOffsetChanged();
		m_heading = m_rawHeading;
		emit headingChanged();
	}
	Q_INVOKABLE void setGps(bool on) {
		m_gpsOn = on;
		QSettings s;
		s.setValue(QStringLiteral("gps/enabled"), on);
		emit gpsOnChanged();
		applyGps(on);
		if (!on)
			clearFix();
		pollPosition();
	}
signals:
	void gpsOnChanged();
	void compassReadyChanged();
	void headingChanged();
	void headingOffsetChanged();
	void noticeChanged();
	void posChanged();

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
	/* pull the gps-nmea entry out of MM's Location dictionary (a{uv}) */
	QString readNmea() {
		if (m_modemPath.isEmpty())
			return QString();
		QDBusConnection bus = QDBusConnection::systemBus();
		QDBusInterface props(MM_SERVICE, m_modemPath,
			QStringLiteral("org.freedesktop.DBus.Properties"), bus);
		QDBusReply<QDBusVariant> r = props.call(QStringLiteral("Get"),
			MM_LOCATION_IFACE, QStringLiteral("Location"));
		if (!r.isValid())
			return QString();
		const QVariant v = r.value().variant();
		if (!v.canConvert<QDBusArgument>())
			return QString();
		const QDBusArgument arg = v.value<QDBusArgument>();
		QString nmea;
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
		return nmea;
	}
	void pollPosition() {
		if (!m_gpsOn) {
			clearFix();
			return;
		}
		if (m_modemPath.isEmpty())
			m_modemPath = modemPath();
		/* MM keeps the LAST NMEA in the property even after the engine
		 * stops producing (e.g. the last outdoor fix), so a fix only
		 * counts while the sentence is still changing: every live GGA
		 * carries a fresh time field. Unchanged for >3s = stale, not a
		 * position. */
		const QString nmea = readNmea();
		const qint64 now = QDateTime::currentMSecsSinceEpoch();
		if (nmea != m_lastNmea) {
			m_lastNmea = nmea;
			m_lastNmeaChangeMs = now;
		}
		const bool fresh = !nmea.isEmpty() && (now - m_lastNmeaChangeMs) < 3000;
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
	/* the rotv stream is 5 Hz (mag/accel/gyro are 25 Hz) and jitters by a
	 * few tenths of a degree; a first-order low-pass on the unwrapped angle
	 * kills the wobble, the QML SmoothedAnimation takes care of the rest */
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
	/* Two-rate fusion, because the rotv stream is only 5 Hz while the
	 * magnetometer/accelerometer run at 25 Hz. On every mag sample we take
	 * the RELATIVE motion of the horizontal field (atan2(-mx, my) tracks
	 * the device's yaw rate whatever the tilt is, over 40ms) and integrate
	 * it into the heading; every 5 Hz rotv sample then pulls the integral
	 * back onto the authoritative, ADSP-calibrated azimuth. Result: 25 Hz
	 * smoothness with 5 Hz accuracy. Below the 0.12 deg noise floor the
	 * deltas are dropped so the needle does not shiver when standing still.
	 * Sign convention verified on device: rotv == atan2(-mx, my) (flat). */
	static void on_mag_sample(SSCSensorMagnetometer *self, gfloat x, gfloat y,
		gfloat z, gpointer user_data) {
		(void) self;
		(void) z;
		auto *ctl = static_cast<GnssCtl *>(user_data);
		const double h = angle_norm(atan2(-x, y) * 180.0 / M_PI);
		if (ctl->m_haveMag) {
			const double d = angle_diff(h, ctl->m_magHeading);
			if (fabs(d) > 0.12)
				ctl->m_rawHeading = angle_norm(ctl->m_rawHeading
					+ 0.45 * d);
			/* tilt changes make the flat formula biased, so the fused
			 * value may not run away from the last authoritative rotv
			 * sample: clamp the deviation to 10 deg and bleed the excess
			 * (r22 first try let an 11 deg excursion through in 3s) */
			if (ctl->m_haveHeading) {
				const double dev = angle_diff(ctl->m_rawHeading,
					ctl->m_rotvHeading);
				if (fabs(dev) > 10.0)
					ctl->m_rawHeading = angle_norm(ctl->m_rotvHeading
						+ (dev > 0 ? 10.0 : -10.0));
			}
		}
		ctl->m_magHeading = h;
		ctl->m_haveMag = true;
		ctl->m_heading = angle_norm(ctl->m_rawHeading + ctl->m_headingOffset);
		emit ctl->headingChanged();
	}
	static void on_compass_sample(SSCSensorCompass *self, gfloat azimuth,
		gpointer user_data) {
		(void) self;
		auto *ctl = static_cast<GnssCtl *>(user_data);
		const double h = angle_norm(azimuth);
		ctl->m_rotvHeading = h;
		if (!ctl->m_haveHeading) {
			ctl->m_rawHeading = h;
			ctl->m_haveHeading = true;
		} else {
			ctl->m_rawHeading = angle_norm(ctl->m_rawHeading
				+ 0.6 * angle_diff(h, ctl->m_rawHeading));
		}
		ctl->m_heading = angle_norm(ctl->m_rawHeading + ctl->m_headingOffset);
		emit ctl->headingChanged();
	}
	void tryOpenCompass() {
		if (m_sensor)
			return;
		g_autoptr(GError) err = nullptr;
		m_sensor = ssc_sensor_compass_new_sync(nullptr, &err);
		if (!m_sensor) {
			g_message("compass: sensor not available: %s",
				err ? err->message : "?");
			return;
		}
		g_signal_connect(m_sensor, "measurement",
			G_CALLBACK(&GnssCtl::on_compass_sample), this);
		/* no error check: if the magnetometer is missing the needle just
		 * moves at the 5 Hz rotv rate */
		m_magSensor = ssc_sensor_magnetometer_new_sync(nullptr, &err);
		if (m_magSensor) {
			g_signal_connect(m_magSensor, "measurement",
				G_CALLBACK(&GnssCtl::on_mag_sample), this);
			if (!ssc_sensor_magnetometer_open_sync(m_magSensor, nullptr,
					&err))
				g_message("compass: magnetometer open failed: %s",
					err ? err->message : "?");
		} else {
			g_message("compass: no magnetometer, 5 Hz only");
		}
		g_clear_error(&err);
		if (!ssc_sensor_compass_open_sync(m_sensor, nullptr, &err)) {
			g_message("compass: open failed: %s",
				err ? err->message : "?");
			g_object_unref(m_sensor);
			m_sensor = nullptr;
			return;
		}
		if (m_retry)
			m_retry->stop();
		g_message("compass: ready");
		m_compassReady = true;
		emit compassReadyChanged();
	}
	void startCompass() {
		if (m_pump)
			return;
		m_compassReady = false;
		emit compassReadyChanged();
		m_pump = new QTimer(this);
		m_pump->setInterval(30);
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
	void stopCompass() {
		if (m_retry) {
			m_retry->stop();
			m_retry->deleteLater();
			m_retry = nullptr;
		}
		if (m_magSensor) {
			ssc_sensor_magnetometer_close_sync(m_magSensor, nullptr, nullptr);
			g_object_unref(m_magSensor);
			m_magSensor = nullptr;
		}
		if (m_sensor) {
			ssc_sensor_compass_close_sync(m_sensor, nullptr, nullptr);
			g_object_unref(m_sensor);
			m_sensor = nullptr;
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
	}

	bool m_gpsOn = true;
	bool m_compassReady = false;
	double m_heading = 0.0;      /* smoothed, offset applied */
	double m_rawHeading = 0.0;   /* fused heading (25 Hz mag deltas) */
	double m_rotvHeading = 0.0;  /* last authoritative 5 Hz azimuth */
	double m_headingOffset = 0.0;
	bool m_haveHeading = false;
	bool m_haveMag = false;
	double m_magHeading = 0.0;
	SSCSensorMagnetometer *m_magSensor = nullptr;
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
	qint64 m_lastNmeaChangeMs = 0;
	QTimer *m_poll = nullptr;
	QTimer *m_pump = nullptr;      /* GLib context pump */
	QTimer *m_retry = nullptr;     /* SSC open retry */
	SSCSensorCompass *m_sensor = nullptr;
};

int main(int argc, char **argv) {
	QGuiApplication app(argc, argv);
	QCoreApplication::setOrganizationName(QStringLiteral("meizu20"));
	QCoreApplication::setApplicationName(QStringLiteral("meizu20-tools"));
	QQmlApplicationEngine engine;
	RingCtl ctl;
	GnssCtl gnss;
	ctl.refresh();
	gnss.load_pref();
	engine.rootContext()->setContextProperty(QStringLiteral("ringctl"), &ctl);
	engine.rootContext()->setContextProperty(QStringLiteral("gnssctl"), &gnss);
	engine.load(QStringLiteral("/usr/share/ringlight/Main.qml"));
	if (engine.rootObjects().isEmpty())
		return 1;
	return app.exec();
}
#include "main.moc"
