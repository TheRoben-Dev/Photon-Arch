#include "icloudkcm.h"

#include <KLocalizedString>
#include <KPluginFactory>
#include <QDateTime>
#include <QDesktopServices>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QTimer>
#include <QUrl>

#include <functional>

K_PLUGIN_CLASS_WITH_JSON(IcloudKcm, "kcm_photon_apple_icloud.json")

static const QString Cli = QStringLiteral("photon-apple");
static const QString Icloud = QStringLiteral("icloud");

IcloudKcm::IcloudKcm(QObject *parent, const KPluginMetaData &data)
    : KQuickConfigModule(parent, data)
{
    setButtons(NoAdditionalButton);
    auto *timer = new QTimer(this);
    timer->setInterval(8000);
    connect(timer, &QTimer::timeout, this, [this] {
        if (!m_busy)
            refresh();
    });
    timer->start();
}

void IcloudKcm::runAsync(const QString &busyText, const QStringList &args, const QByteArray &input,
                         const std::function<void(bool, const QByteArray &)> &done)
{
    if (m_busy)
        return;
    m_busy = true;
    m_busyText = busyText;
    if (!busyText.isEmpty())
        m_error.clear();
    Q_EMIT stateChanged();
    auto *p = new QProcess(this);
    m_proc = p;
    connect(p, &QProcess::finished, this, [this, p, args, done](int code, QProcess::ExitStatus status) {
        const bool ok = status == QProcess::NormalExit && code == 0;
        const QByteArray out = p->readAllStandardOutput();
        const QString err = QString::fromUtf8(p->readAllStandardError()).trimmed();
        p->deleteLater();
        m_proc = nullptr;
        m_busy = false;
        m_busyText.clear();
        if (!ok && code == 126)
            m_error = i18n("Not done: the password was not given.");
        else if (!ok && !err.isEmpty())
            m_error = err.section(QLatin1Char('\n'), -1).remove(QStringLiteral("photon-apple: "));
        Q_EMIT stateChanged();
        if (done)
            done(ok, out);
        if (args.value(1) != QLatin1String("status"))
            refresh();
    });
    p->start(Cli, args);
    if (!input.isEmpty()) {
        p->write(input);
        p->closeWriteChannel();
    }
}

void IcloudKcm::readStatus(const QByteArray &json)
{
    const QJsonObject o = QJsonDocument::fromJson(json).object();
    if (o.isEmpty())
        return;
    m_pimInstalled = o.value(QStringLiteral("pimInstalled")).toBool();
    m_calendars = o.value(QStringLiteral("calendars")).toArray().toVariantList();
    m_rcloneInstalled = o.value(QStringLiteral("rcloneInstalled")).toBool();
    m_appleId = o.value(QStringLiteral("appleId")).toString();
    m_connected = o.value(QStringLiteral("connected")).toBool();
    m_pendingCode = o.value(QStringLiteral("pendingCode")).toBool();
    m_expired = o.value(QStringLiteral("expired")).toBool();
    m_drive = o.value(QStringLiteral("drive")).toBool();
    m_photos = o.value(QStringLiteral("photos")).toBool();
    m_folder = o.value(QStringLiteral("folder")).toString();
    // Apple's trust lasts 30 days from the sign-in.
    const qint64 at = o.value(QStringLiteral("connectedAt")).toInteger(0);
    m_daysLeft = at > 0 ? qMax<qint64>(0, 30 - (QDateTime::currentSecsSinceEpoch() - at) / 86400) : -1;
    Q_EMIT stateChanged();
}

void IcloudKcm::refresh()
{
    runAsync(QString(), {Icloud, QStringLiteral("status"), QStringLiteral("--json")}, {}, [this](bool ok, const QByteArray &out) {
        if (ok)
            readStatus(out);
    });
}

void IcloudKcm::load()
{
    m_error.clear();
    refresh();
}

void IcloudKcm::addCalendars()
{
    runAsync(m_pimInstalled ? i18n("Opening the calendar setup…") : i18n("Installing KDE's calendar and contacts parts…"),
             {Icloud, QStringLiteral("calendars"), QStringLiteral("add")}, {});
}

void IcloudKcm::openCalendarApp()
{
    QProcess::startDetached(QStringLiteral("merkuro-calendar"), {});
}

void IcloudKcm::handleSignIn(bool ok, const QByteArray &out)
{
    const QJsonObject o = QJsonDocument::fromJson(out).object();
    const QString state = o.value(QStringLiteral("state")).toString();
    if (state == QLatin1String("error") || (!ok && m_error.isEmpty()))
        m_error = o.value(QStringLiteral("error")).toString(i18n("Signing in to iCloud did not work."));
    else if (state == QLatin1String("needs-input"))
        m_error = i18n("Apple asked for something Photon does not handle yet (%1). Try again in a terminal: rclone config.",
                       o.value(QStringLiteral("question")).toString());
    Q_EMIT stateChanged();
}

void IcloudKcm::connectAccount(const QString &appleId, const QString &password)
{
    runAsync(i18n("Signing in… Apple sends a code to your iPhone, iPad or Mac."), {Icloud, QStringLiteral("connect"), appleId.trimmed()},
             password.toUtf8() + '\n', [this](bool ok, const QByteArray &out) {
                 handleSignIn(ok, out);
             });
}

void IcloudKcm::sendCode(const QString &code)
{
    runAsync(i18n("Checking the code…"), {Icloud, QStringLiteral("code"), code.trimmed()}, {}, [this](bool ok, const QByteArray &out) {
        handleSignIn(ok, out);
        // First sign-in: turn Drive on, which is what most people came for.
        if (ok && QJsonDocument::fromJson(out).object().value(QStringLiteral("state")).toString() == QLatin1String("connected") && !m_drive)
            setDrive(true);
    });
}

void IcloudKcm::setDrive(bool on)
{
    runAsync(on ? i18n("Connecting iCloud Drive…") : i18n("Disconnecting iCloud Drive…"),
             {Icloud, on ? QStringLiteral("enable") : QStringLiteral("disable"), QStringLiteral("drive")}, {});
}

void IcloudKcm::setPhotos(bool on)
{
    runAsync(on ? i18n("Connecting iCloud Photos…") : i18n("Disconnecting iCloud Photos…"),
             {Icloud, on ? QStringLiteral("enable") : QStringLiteral("disable"), QStringLiteral("photos")}, {});
}

void IcloudKcm::disconnectAccount()
{
    runAsync(i18n("Signing out…"), {Icloud, QStringLiteral("disconnect")}, {});
}

void IcloudKcm::openFolder()
{
    QDesktopServices::openUrl(QUrl::fromLocalFile(m_folder));
}

#include "icloudkcm.moc"
