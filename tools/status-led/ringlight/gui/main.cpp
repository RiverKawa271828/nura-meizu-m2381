/* main.cpp — RingLight GUI shell: loads the QML UI and applies modes.
 * Unprivileged: /var/lib/ringlight/mode is user-writable (tmpfiles), the boot
 * service reads it; restarting the unit previews for 10s (polkit rule allows
 * the active local session, unit-scoped, password-free). Row-click previews a
 * mode WITHOUT changing the boot selection (restored after 11s). */
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QDir>
#include <QFile>
#include <QObject>
#include <QProcess>
#include <QTimer>

static const QString MODE_PATH = QStringLiteral("/var/lib/ringlight/mode");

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
public:
	using QObject::QObject;
	Q_INVOKABLE QString currentMode() const {
		QFile f(MODE_PATH);
		if (!f.open(QIODevice::ReadOnly))
			return QStringLiteral("flow");
		QString s = QString::fromUtf8(f.readAll()).trimmed();
		return s.isEmpty() ? QStringLiteral("flow") : s;
	}
	Q_INVOKABLE void select(const QString &mode) { /* persistent boot choice */
		if (!write_mode(mode))
			return;
		/* enable = this switch opts the animation into boot; restart previews */
		QProcess::startDetached("sh",
			{ "-c", "systemctl enable ringlight-boot.service && "
			    "systemctl restart ringlight-boot.service" });
	}
	Q_INVOKABLE void preview(const QString &mode) { /* 10s try, then restore */
		QString cur = currentMode();
		if (!write_mode(mode))
			return;
		QProcess::startDetached("systemctl",
			{ "restart", "ringlight-boot.service" });
		QString keep = cur;
		QTimer::singleShot(11000, [keep] { write_mode(keep); });
	}
	Q_INVOKABLE void lightsOff() {
		QProcess::startDetached("systemctl",
			{ "stop", "ringlight-boot.service" });
	}
};

int main(int argc, char *argv[]) {
	QGuiApplication app(argc, argv);
	QQmlApplicationEngine engine;
	RingCtl ctl;
	engine.rootContext()->setContextProperty(QStringLiteral("ringctl"), &ctl);
	engine.load(QStringLiteral("/usr/share/ringlight/RingLight.qml"));
	if (engine.rootObjects().isEmpty())
		return 1;
	return app.exec();
}
#include "main.moc"
