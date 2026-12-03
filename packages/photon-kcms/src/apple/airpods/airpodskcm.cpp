#include "airpodskcm.h"

#include <KLocalizedString>
#include <KPluginFactory>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QTimer>

K_PLUGIN_CLASS_WITH_JSON(AirpodsKcm, "kcm_photon_apple_airpods.json")

AirpodsKcm::AirpodsKcm(QObject *parent, const KPluginMetaData &data)
    : KQuickConfigModule(parent, data)
{
    setButtons(NoAdditionalButton);
    auto *timer = new QTimer(this);
    timer->setInterval(5000);
    connect(timer, &QTimer::timeout, this, [this] {
        if (!m_busy)
            refresh();
    });
    timer->start();
}

void AirpodsKcm::refresh()
{
    QProcess p;
    p.start(QStringLiteral("photon-apple"), {QStringLiteral("airpods"), QStringLiteral("status"), QStringLiteral("--json")});
    if (!p.waitForFinished(10000) || p.exitCode() != 0)
        return;
    const QJsonObject o = QJsonDocument::fromJson(p.readAllStandardOutput()).object();
    m_featuresOn = o.value(QStringLiteral("featuresOn")).toBool();
    m_installed = o.value(QStringLiteral("librepodsInstalled")).toBool();
    m_running = o.value(QStringLiteral("running")).toBool();
    m_airpods = o.value(QStringLiteral("airpods")).toArray().toVariantList();
    Q_EMIT stateChanged();
}

void AirpodsKcm::load()
{
    refresh();
}

void AirpodsKcm::setFeatures(bool on)
{
    if (m_busy)
        return;
    m_busy = true;
    m_error.clear();
    m_notice.clear();
    Q_EMIT stateChanged();
    // Installing LibrePods and the password prompt take a while: run in the background.
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [this, p, on](int code, QProcess::ExitStatus status) {
        const QString err = QString::fromUtf8(p->readAllStandardError()).trimmed();
        p->deleteLater();
        m_busy = false;
        if (status != QProcess::NormalExit || code != 0)
            m_error = code == 126 ? i18n("Not changed: the password was not given.")
                                  : err.section(QLatin1Char('\n'), -1).remove(QStringLiteral("photon-apple: "));
        else if (on)
            m_notice = i18n("On. Forget your AirPods in Bluetooth and pair them again once, so they see the change.");
        refresh();
    });
    p->start(QStringLiteral("photon-apple"), {QStringLiteral("airpods"), on ? QStringLiteral("on") : QStringLiteral("off")});
}

void AirpodsKcm::openLibrePods()
{
    QProcess::startDetached(QStringLiteral("librepods"), {});
}

void AirpodsKcm::openBluetooth()
{
    QProcess::startDetached(QStringLiteral("kcmshell6"), {QStringLiteral("kcm_bluetooth")});
}

#include "airpodskcm.moc"
