#include "airplaykcm.h"

#include <KLocalizedString>
#include <KPluginFactory>
#include <QJsonArray>
#include <QJsonDocument>
#include <QProcess>
#include <QRegularExpression>
#include <QTimer>

K_PLUGIN_CLASS_WITH_JSON(AirplayKcm, "kcm_photon_airplay.json")

static const QString Cli = QStringLiteral("photon-airplay");

AirplayKcm::AirplayKcm(QObject *parent, const KPluginMetaData &data)
    : KQuickConfigModule(parent, data)
{
    setButtons(Apply | Default);
    // Service state changes on its own (a device connects, a service starts
    // after Apply): keep the status rows fresh while the page is open.
    auto *timer = new QTimer(this);
    timer->setInterval(4000);
    connect(timer, &QTimer::timeout, this, &AirplayKcm::refresh);
    timer->start();
}

bool AirplayKcm::run(const QStringList &args, QByteArray *out)
{
    QProcess p;
    p.start(Cli, args);
    if (!p.waitForFinished(15000) || p.exitStatus() != QProcess::NormalExit || p.exitCode() != 0) {
        const QString err = QString::fromUtf8(p.readAllStandardError()).trimmed();
        m_error = err.isEmpty() ? i18n("photon-airplay %1 failed", args.join(QLatin1Char(' '))) : err;
        Q_EMIT stateChanged();
        return false;
    }
    if (out)
        *out = p.readAllStandardOutput();
    return true;
}

void AirplayKcm::readStatus(bool settingsToo)
{
    QByteArray out;
    if (!run({QStringLiteral("status"), QStringLiteral("--json")}, &out))
        return;
    const QJsonObject o = QJsonDocument::fromJson(out).object();
    if (o.isEmpty()) {
        m_error = i18n("Could not read AirPlay's status.");
        Q_EMIT stateChanged();
        return;
    }
    const QJsonObject s = o.value(QStringLiteral("services")).toObject();
    m_audioState = s.value(QStringLiteral("audio")).toString();
    m_screenState = s.value(QStringLiteral("screen")).toString();
    m_nqptpState = s.value(QStringLiteral("nqptp")).toString();
    m_avahiState = s.value(QStringLiteral("avahi")).toString();
    m_hostname = o.value(QStringLiteral("hostname")).toString();
    m_screenPorts = o.value(QStringLiteral("screenPorts")).toString();
    m_firewall = o.value(QStringLiteral("firewall")).toBool();
    if (settingsToo) {
        m_saved = o;
        m_name = o.value(QStringLiteral("configuredName")).toString();
        m_audio = o.value(QStringLiteral("audio")).toBool();
        m_screen = o.value(QStringLiteral("screen")).toBool();
        m_fullscreen = o.value(QStringLiteral("fullscreen")).toBool();
        m_send = o.value(QStringLiteral("send")).toBool();
        m_pin = o.value(QStringLiteral("pin")).toString();
        Q_EMIT changed();
    }
    Q_EMIT stateChanged();
}

// AirPlay speakers that PipeWire's RAOP discovery found, by description.
void AirplayKcm::readSpeakers()
{
    QProcess p;
    p.start(QStringLiteral("pactl"), {QStringLiteral("-f"), QStringLiteral("json"), QStringLiteral("list"), QStringLiteral("sinks")});
    QStringList found;
    if (p.waitForFinished(5000) && p.exitCode() == 0) {
        const QJsonArray sinks = QJsonDocument::fromJson(p.readAllStandardOutput()).array();
        for (const auto &v : sinks) {
            const QJsonObject sink = v.toObject();
            if (sink.value(QStringLiteral("name")).toString().startsWith(QLatin1String("raop_sink")))
                found << sink.value(QStringLiteral("description")).toString();
        }
    }
    found.sort(Qt::CaseInsensitive);
    if (found != m_speakers) {
        m_speakers = found;
        Q_EMIT stateChanged();
    }
}

void AirplayKcm::refresh()
{
    readStatus(false);
    readSpeakers();
}

void AirplayKcm::load()
{
    m_error.clear();
    readStatus(true);
    readSpeakers();
    setNeedsSave(false);
}

static QString yn(bool b) { return b ? QStringLiteral("yes") : QStringLiteral("no"); }

void AirplayKcm::save()
{
    if (!nameValid() || !pinValid())
        return;
    m_error.clear();
    const QList<QPair<QString, QString>> values = {
        {QStringLiteral("AIRPLAY_NAME"), m_name.trimmed()},
        {QStringLiteral("AIRPLAY_AUDIO"), yn(m_audio)},
        {QStringLiteral("AIRPLAY_SCREEN"), yn(m_screen)},
        {QStringLiteral("AIRPLAY_SCREEN_FULLSCREEN"), yn(m_fullscreen)},
        {QStringLiteral("AIRPLAY_SCREEN_PIN"), m_pin},
        {QStringLiteral("AIRPLAY_SEND"), yn(m_send)},
    };
    for (const auto &kv : values) {
        if (!run({QStringLiteral("set"), kv.first, kv.second}))
            return;
    }
    run({QStringLiteral("apply")});
    load();
}

void AirplayKcm::defaults()
{
    m_name.clear();
    m_audio = m_screen = m_send = true;
    m_fullscreen = false;
    m_pin.clear();
    Q_EMIT changed();
    updateNeedsSave();
}

bool AirplayKcm::nameValid() const
{
    static const QRegularExpression bad(QStringLiteral("[\"\\\;\\n]"));
    return m_name.size() <= 50 && !m_name.contains(bad);
}

bool AirplayKcm::pinValid() const
{
    static const QRegularExpression four(QStringLiteral("^[0-9]{4}$"));
    return m_pin.isEmpty() || four.match(m_pin).hasMatch();
}

void AirplayKcm::updateNeedsSave()
{
    const bool dirty = m_name != m_saved.value(QStringLiteral("configuredName")).toString()
        || m_audio != m_saved.value(QStringLiteral("audio")).toBool()
        || m_screen != m_saved.value(QStringLiteral("screen")).toBool()
        || m_fullscreen != m_saved.value(QStringLiteral("fullscreen")).toBool()
        || m_send != m_saved.value(QStringLiteral("send")).toBool()
        || m_pin != m_saved.value(QStringLiteral("pin")).toString();
    setNeedsSave(dirty && nameValid() && pinValid());
    setRepresentsDefaults(m_name.isEmpty() && m_audio && m_screen && !m_fullscreen && m_send && m_pin.isEmpty());
}

#define SETTER(fn, member, type)                                                                                                                               \
    void AirplayKcm::fn(type v)                                                                                                                                \
    {                                                                                                                                                          \
        if (member == v)                                                                                                                                       \
            return;                                                                                                                                            \
        member = v;                                                                                                                                            \
        Q_EMIT changed();                                                                                                                                      \
        updateNeedsSave();                                                                                                                                     \
    }
SETTER(setName, m_name, const QString &)
SETTER(setAudio, m_audio, bool)
SETTER(setScreen, m_screen, bool)
SETTER(setFullscreen, m_fullscreen, bool)
SETTER(setSend, m_send, bool)
SETTER(setPin, m_pin, const QString &)

#include "airplaykcm.moc"
