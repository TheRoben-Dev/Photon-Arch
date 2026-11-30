#include "musickcm.h"

#include <KLocalizedString>
#include <KPluginFactory>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>

K_PLUGIN_CLASS_WITH_JSON(MusicKcm, "kcm_photon_apple_music.json")

MusicKcm::MusicKcm(QObject *parent, const KPluginMetaData &data)
    : KQuickConfigModule(parent, data)
{
    setButtons(NoAdditionalButton);
}

void MusicKcm::refresh()
{
    QProcess p;
    p.start(QStringLiteral("photon-apple"), {QStringLiteral("music"), QStringLiteral("status"), QStringLiteral("--json")});
    if (!p.waitForFinished(10000) || p.exitCode() != 0)
        return;
    const QJsonObject o = QJsonDocument::fromJson(p.readAllStandardOutput()).object();
    m_flatpak = o.value(QStringLiteral("flatpak")).toBool();
    m_cider = o.value(QStringLiteral("cider")).toBool();
    m_sidra = o.value(QStringLiteral("sidra")).toBool();
    Q_EMIT stateChanged();
}

void MusicKcm::load()
{
    refresh();
}

void MusicKcm::install(const QString &app)
{
    if (m_busy)
        return;
    m_busy = true;
    m_busyApp = app;
    m_error.clear();
    Q_EMIT stateChanged();
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [this, p](int code, QProcess::ExitStatus status) {
        const QString err = QString::fromUtf8(p->readAllStandardError()).trimmed();
        p->deleteLater();
        m_busy = false;
        m_busyApp.clear();
        if (status != QProcess::NormalExit || code != 0)
            m_error = code == 126 ? i18n("Not installed: the password was not given.")
                                  : err.isEmpty() ? i18n("Installing did not work.") : err.section(QLatin1Char('\n'), -1);
        refresh();
    });
    p->start(QStringLiteral("photon-apple"), {QStringLiteral("music"), QStringLiteral("install"), app});
}

void MusicKcm::open(const QString &app)
{
    QProcess::startDetached(QStringLiteral("photon-apple"), {QStringLiteral("music"), QStringLiteral("open"), app});
}

#include "musickcm.moc"
