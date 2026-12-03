#include "airdropkcm.h"

#include <KLocalizedString>
#include <KPluginFactory>
#include <QDesktopServices>
#include <QDir>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QTimer>
#include <QUrl>

K_PLUGIN_CLASS_WITH_JSON(AirdropKcm, "kcm_photon_apple_airdrop.json")

AirdropKcm::AirdropKcm(QObject *parent, const KPluginMetaData &data)
    : KQuickConfigModule(parent, data)
{
    setButtons(NoAdditionalButton);
    auto *timer = new QTimer(this);
    timer->setInterval(6000);
    connect(timer, &QTimer::timeout, this, [this] {
        if (!m_busy)
            refresh();
    });
    timer->start();
}

void AirdropKcm::refresh()
{
    QProcess p;
    p.start(QStringLiteral("photon-apple"), {QStringLiteral("airdrop"), QStringLiteral("status"), QStringLiteral("--json")});
    if (!p.waitForFinished(15000) || p.exitCode() != 0)
        return;
    const QJsonObject o = QJsonDocument::fromJson(p.readAllStandardOutput()).object();
    m_flatpak = o.value(QStringLiteral("flatpak")).toBool();
    m_localsend = o.value(QStringLiteral("localsend")).toBool();
    m_adapters = o.value(QStringLiteral("adapters")).toArray().toVariantList();
    m_onlineVia = o.value(QStringLiteral("onlineVia")).toString();
    m_running = o.value(QStringLiteral("running")).toBool();
    m_receiving = o.value(QStringLiteral("receiving")).toBool();
    m_folder = o.value(QStringLiteral("folder")).toString();
    Q_EMIT stateChanged();
}

void AirdropKcm::load()
{
    refresh();
}

void AirdropKcm::runAsync(const QString &busyText, const QStringList &args)
{
    if (m_busy)
        return;
    m_busy = true;
    m_busyText = busyText;
    m_error.clear();
    Q_EMIT stateChanged();
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [this, p](int code, QProcess::ExitStatus status) {
        const QString err = QString::fromUtf8(p->readAllStandardError()).trimmed();
        p->deleteLater();
        m_busy = false;
        m_busyText.clear();
        if (status != QProcess::NormalExit || code != 0)
            m_error = code == 126 ? i18n("Not done: the password was not given.")
                                  : err.section(QLatin1Char('\n'), -1).remove(QStringLiteral("photon-apple: ")).remove(QStringLiteral("photon-apple-root: "));
        refresh();
    });
    p->start(QStringLiteral("photon-apple"), args);
}

void AirdropKcm::installLocalSend()
{
    runAsync(i18n("Installing LocalSend from Flathub…"), {QStringLiteral("localsend"), QStringLiteral("install")});
}

void AirdropKcm::openLocalSend()
{
    QProcess::startDetached(QStringLiteral("photon-apple"), {QStringLiteral("localsend"), QStringLiteral("open")});
}

void AirdropKcm::startAirDrop(const QString &adapter)
{
    runAsync(i18n("Starting AirDrop on %1…", adapter), {QStringLiteral("airdrop"), QStringLiteral("on"), adapter});
}

void AirdropKcm::stopAirDrop()
{
    runAsync(i18n("Stopping AirDrop…"), {QStringLiteral("airdrop"), QStringLiteral("off")});
}

void AirdropKcm::openFolder()
{
    QDir().mkpath(m_folder);
    QDesktopServices::openUrl(QUrl::fromLocalFile(m_folder));
}

#include "airdropkcm.moc"
