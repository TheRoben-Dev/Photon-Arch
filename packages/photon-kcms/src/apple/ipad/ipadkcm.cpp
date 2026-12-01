#include "ipadkcm.h"

#include <KLocalizedString>
#include <KPluginFactory>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QTimer>

K_PLUGIN_CLASS_WITH_JSON(IpadKcm, "kcm_photon_apple_ipad.json")

static QByteArray cli(const QStringList &args)
{
    QProcess p;
    p.start(QStringLiteral("photon-apple"), args);
    if (!p.waitForFinished(10000) || p.exitCode() != 0)
        return {};
    return p.readAllStandardOutput();
}

IpadKcm::IpadKcm(QObject *parent, const KPluginMetaData &data)
    : KQuickConfigModule(parent, data)
{
    setButtons(NoAdditionalButton);
    m_models = QJsonDocument::fromJson(cli({QStringLiteral("ipad"), QStringLiteral("models"), QStringLiteral("--json")})).array().toVariantList();
    auto *timer = new QTimer(this);
    timer->setInterval(5000);
    connect(timer, &QTimer::timeout, this, [this] {
        if (!m_busy)
            refresh();
    });
    timer->start();
}

void IpadKcm::refresh()
{
    const QJsonObject o = QJsonDocument::fromJson(cli({QStringLiteral("ipad"), QStringLiteral("status"), QStringLiteral("--json")})).object();
    if (o.isEmpty())
        return;
    m_running = o.value(QStringLiteral("running")).toBool();
    if (!m_busy)
        m_model = o.value(QStringLiteral("model")).toString(m_model);
    m_password = o.value(QStringLiteral("password")).toString();
    m_port = o.value(QStringLiteral("port")).toInt(5901);
    m_hostname = o.value(QStringLiteral("hostname")).toString();
    m_addresses.clear();
    for (const QJsonValue &v : o.value(QStringLiteral("addresses")).toArray())
        m_addresses << v.toString();
    Q_EMIT stateChanged();
}

void IpadKcm::load()
{
    refresh();
}

void IpadKcm::setModel(const QString &m)
{
    if (m == m_model)
        return;
    m_model = m;
    Q_EMIT stateChanged();
    if (m_running)
        start(); // new size: restart the screen
}

void IpadKcm::runAsync(const QStringList &args)
{
    if (m_busy)
        return;
    m_busy = true;
    m_error.clear();
    Q_EMIT stateChanged();
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [this, p](int code, QProcess::ExitStatus status) {
        const QString err = QString::fromUtf8(p->readAllStandardError()).trimmed();
        p->deleteLater();
        m_busy = false;
        if (status != QProcess::NormalExit || code != 0)
            m_error = code == 126 ? i18n("Not started: the password was not given.")
                                  : err.section(QLatin1Char('\n'), -1).remove(QStringLiteral("photon-apple: "));
        refresh();
    });
    p->start(QStringLiteral("photon-apple"), args);
}

void IpadKcm::start()
{
    runAsync({QStringLiteral("ipad"), QStringLiteral("start"), m_model});
}

void IpadKcm::stop()
{
    runAsync({QStringLiteral("ipad"), QStringLiteral("stop")});
}

void IpadKcm::openDisplaySettings()
{
    QProcess::startDetached(QStringLiteral("kcmshell6"), {QStringLiteral("kcm_kscreen")});
}

#include "ipadkcm.moc"
