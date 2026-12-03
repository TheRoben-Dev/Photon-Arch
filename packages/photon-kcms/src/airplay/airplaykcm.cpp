#include "airplaykcm.h"

#include <KLocalizedString>
#include <KPluginFactory>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusVariant>
#include <QJsonArray>
#include <QJsonDocument>
#include <QProcess>
#include <QRegularExpression>
#include <QTimer>

K_PLUGIN_CLASS_WITH_JSON(AirplayKcm, "kcm_photon_airplay.json")

static const QString Cli = QStringLiteral("photon-airplay");
static const QChar GroupSep = QLatin1Char('|');

AirplayKcm::AirplayKcm(QObject *parent, const KPluginMetaData &data)
    : KQuickConfigModule(parent, data)
{
    setButtons(Apply | Default);
    // Service state changes on its own (a device connects, a speaker appears,
    // a service starts after Apply): keep the live rows fresh while the page
    // is open.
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

static QString str(const QJsonObject &o, const char *key) { return o.value(QLatin1String(key)).toString(); }
static bool flag(const QJsonObject &o, const char *key) { return o.value(QLatin1String(key)).toBool(); }
static int num(const QJsonObject &o, const char *key) { return o.value(QLatin1String(key)).toInt(); }

static QStringList splitGroup(const QString &s)
{
    QStringList l = s.split(GroupSep, Qt::SkipEmptyParts);
    l.sort(Qt::CaseInsensitive);
    return l;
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
    m_audioState = str(s, "audio");
    m_screenState = str(s, "screen");
    m_nqptpState = str(s, "nqptp");
    m_avahiState = str(s, "avahi");
    m_hostname = str(o, "hostname");
    m_screenPorts = str(o, "screenPorts");
    m_firewall = flag(o, "firewall");
    m_screenPairedDevices = num(o, "screenPairedDevices");
    m_effectivePin = str(o, "effectivePin");
    m_networks = o.value(QStringLiteral("networks")).toArray().toVariantList();
    if (settingsToo) {
        m_saved = o;
        m_name = str(o, "configuredName");
        m_audio = flag(o, "audio");
        m_audioOutput = str(o, "audioOutput");
        m_fixedVolume = flag(o, "fixedVolume");
        m_classicAudio = str(o, "audioMode") == QLatin1String("classic");
        m_offsetMs = num(o, "offsetMs");
        m_screen = flag(o, "screen");
        m_fullscreen = flag(o, "fullscreen");
        m_screenResolution = str(o, "screenResolution");
        m_screenFps = num(o, "screenFps");
        m_screenTakeover = flag(o, "screenTakeover");
        m_pin = str(o, "pin");
        m_send = flag(o, "send");
        m_sendGroup = splitGroup(str(o, "sendGroup"));
        m_sendFavourite = str(o, "sendFavourite");
        Q_EMIT changed();
    }
    Q_EMIT stateChanged();
}

// AirPlay speakers that PipeWire's RAOP discovery found, and the computer's
// other outputs (for "play received audio through").
void AirplayKcm::readSpeakers()
{
    auto list = [](const QString &what) {
        QVariantList l;
        QProcess p;
        p.start(Cli, {QStringLiteral("speakers"), what});
        if (p.waitForFinished(8000) && p.exitCode() == 0)
            l = QJsonDocument::fromJson(p.readAllStandardOutput()).array().toVariantList();
        return l;
    };
    const QVariantList speakers = list(QStringLiteral("list"));
    const QVariantList outputs = list(QStringLiteral("outputs"));
    if (speakers != m_speakers || outputs != m_outputs) {
        m_speakers = speakers;
        m_outputs = outputs;
        Q_EMIT stateChanged();
    }
}

// What an Apple device is playing here, from shairport-sync's D-Bus and MPRIS
// interfaces on the session bus. Missing interfaces just mean nothing plays.
static QVariant dbusProperty(const QString &service, const QString &path, const QString &iface, const QString &prop)
{
    QDBusMessage m = QDBusMessage::createMethodCall(service, path, QStringLiteral("org.freedesktop.DBus.Properties"), QStringLiteral("Get"));
    m << iface << prop;
    const QDBusMessage r = QDBusConnection::sessionBus().call(m, QDBus::Block, 1000);
    if (r.type() != QDBusMessage::ReplyMessage || r.arguments().isEmpty())
        return {};
    return r.arguments().first().value<QDBusVariant>().variant();
}

void AirplayKcm::readNowPlaying()
{
    const QString sps = QStringLiteral("org.gnome.ShairportSync");
    const QString spsPath = QStringLiteral("/org/gnome/ShairportSync");
    const QString mpris = QStringLiteral("org.mpris.MediaPlayer2.ShairportSync");
    const QString mprisPath = QStringLiteral("/org/mpris/MediaPlayer2");

    bool playing = false;
    QString from, title, artist;
    if (m_audio && m_audioState == QLatin1String("active")) {
        playing = dbusProperty(sps, spsPath, sps, QStringLiteral("Active")).toBool();
        if (playing) {
            from = dbusProperty(sps, spsPath, sps + QStringLiteral(".RemoteControl"), QStringLiteral("ClientName")).toString();
            const QVariant md = dbusProperty(mpris, mprisPath, QStringLiteral("org.mpris.MediaPlayer2.Player"), QStringLiteral("Metadata"));
            QVariantMap map;
            if (md.canConvert<QDBusArgument>())
                map = qdbus_cast<QVariantMap>(md.value<QDBusArgument>());
            else
                map = md.toMap();
            title = map.value(QStringLiteral("xesam:title")).toString();
            artist = map.value(QStringLiteral("xesam:artist")).toStringList().join(QStringLiteral(", "));
        }
    }
    if (playing != m_playing || from != m_playingFrom || title != m_playingTitle || artist != m_playingArtist) {
        m_playing = playing;
        m_playingFrom = from;
        m_playingTitle = title;
        m_playingArtist = artist;
        Q_EMIT stateChanged();
    }
}

void AirplayKcm::refresh()
{
    readStatus(false);
    readSpeakers();
    readNowPlaying();
}

void AirplayKcm::load()
{
    m_error.clear();
    readStatus(true);
    readSpeakers();
    readNowPlaying();
    setNeedsSave(false);
    setRepresentsDefaults(isDefault());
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
        {QStringLiteral("AIRPLAY_AUDIO_OUTPUT"), m_audioOutput},
        {QStringLiteral("AIRPLAY_AUDIO_FIXED_VOLUME"), yn(m_fixedVolume)},
        {QStringLiteral("AIRPLAY_AUDIO_MODE"), m_classicAudio ? QStringLiteral("classic") : QStringLiteral("airplay2")},
        {QStringLiteral("AIRPLAY_AUDIO_OFFSET_MS"), QString::number(m_offsetMs)},
        {QStringLiteral("AIRPLAY_SCREEN"), yn(m_screen)},
        {QStringLiteral("AIRPLAY_SCREEN_FULLSCREEN"), yn(m_fullscreen)},
        {QStringLiteral("AIRPLAY_SCREEN_RESOLUTION"), m_screenResolution},
        {QStringLiteral("AIRPLAY_SCREEN_FPS"), QString::number(m_screenFps)},
        {QStringLiteral("AIRPLAY_SCREEN_TAKEOVER"), yn(m_screenTakeover)},
        {QStringLiteral("AIRPLAY_SCREEN_PIN"), m_pin},
        {QStringLiteral("AIRPLAY_SEND"), yn(m_send)},
        {QStringLiteral("AIRPLAY_SEND_GROUP"), m_sendGroup.join(GroupSep)},
        {QStringLiteral("AIRPLAY_SEND_FAVOURITE"), m_sendFavourite},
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
    m_audioOutput.clear();
    m_fixedVolume = false;
    m_classicAudio = false;
    m_offsetMs = 0;
    m_fullscreen = false;
    m_screenResolution = QStringLiteral("auto");
    m_screenFps = 60;
    m_screenTakeover = false;
    m_pin.clear();
    m_sendGroup.clear();
    m_sendFavourite.clear();
    Q_EMIT changed();
    updateNeedsSave();
}

bool AirplayKcm::isDefault() const
{
    return m_name.isEmpty() && m_audio && m_audioOutput.isEmpty() && !m_fixedVolume && !m_classicAudio && m_offsetMs == 0 && m_screen && !m_fullscreen
        && m_screenResolution == QLatin1String("auto") && m_screenFps == 60 && !m_screenTakeover && m_pin.isEmpty() && m_send
        && m_sendGroup.isEmpty() && m_sendFavourite.isEmpty();
}

void AirplayKcm::setSpeakerVolume(const QString &sink, int percent)
{
    run({QStringLiteral("speakers"), QStringLiteral("volume"), sink, QString::number(qBound(0, percent, 150))});
}

void AirplayKcm::playOn(const QString &sink)
{
    if (run({QStringLiteral("speakers"), QStringLiteral("default"), sink}))
        readSpeakers();
}

// Back to this computer's own output, whatever state the speakers are in.
void AirplayKcm::playLocal()
{
    if (run({QStringLiteral("speakers"), QStringLiteral("local")}))
        readSpeakers();
}

void AirplayKcm::disconnectAudio()
{
    if (run({QStringLiteral("disconnect")}))
        readNowPlaying();
}

void AirplayKcm::forgetScreenDevices()
{
    if (run({QStringLiteral("forget-screen-devices")}))
        readStatus(false);
}

void AirplayKcm::setInGroup(const QString &description, bool in)
{
    QStringList g = m_sendGroup;
    g.removeAll(description);
    if (in)
        g << description;
    g.sort(Qt::CaseInsensitive);
    setSendGroup(g);
}

void AirplayKcm::setHomeNetwork(bool home)
{
    if (run({QStringLiteral("home"), home ? QStringLiteral("on") : QStringLiteral("off")}))
        readStatus(false);
}

bool AirplayKcm::nameValid() const
{
    static const QRegularExpression bad(QStringLiteral("[\"\\\\;\\n]"));
    return m_name.size() <= 50 && !m_name.contains(bad);
}

bool AirplayKcm::pinValid() const
{
    static const QRegularExpression four(QStringLiteral("^[0-9]{4}$"));
    return m_pin.isEmpty() || four.match(m_pin).hasMatch();
}

void AirplayKcm::updateNeedsSave()
{
    const QJsonObject &o = m_saved;
    const bool dirty = m_name != str(o, "configuredName") || m_audio != flag(o, "audio") || m_audioOutput != str(o, "audioOutput")
        || m_fixedVolume != flag(o, "fixedVolume") || m_classicAudio != (str(o, "audioMode") == QLatin1String("classic")) || m_offsetMs != num(o, "offsetMs") || m_screen != flag(o, "screen")
        || m_fullscreen != flag(o, "fullscreen") || m_screenResolution != str(o, "screenResolution") || m_screenFps != num(o, "screenFps")
        || m_screenTakeover != flag(o, "screenTakeover") || m_pin != str(o, "pin") || m_send != flag(o, "send")
        || m_sendGroup != splitGroup(str(o, "sendGroup")) || m_sendFavourite != str(o, "sendFavourite");
    setNeedsSave(dirty && nameValid() && pinValid());
    setRepresentsDefaults(isDefault());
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
SETTER(setAudioOutput, m_audioOutput, const QString &)
SETTER(setFixedVolume, m_fixedVolume, bool)
SETTER(setClassicAudio, m_classicAudio, bool)
SETTER(setScreen, m_screen, bool)
SETTER(setFullscreen, m_fullscreen, bool)
SETTER(setScreenResolution, m_screenResolution, const QString &)
SETTER(setScreenTakeover, m_screenTakeover, bool)
SETTER(setPin, m_pin, const QString &)
SETTER(setSend, m_send, bool)
SETTER(setSendGroup, m_sendGroup, const QStringList &)
SETTER(setSendFavourite, m_sendFavourite, const QString &)

void AirplayKcm::setOffsetMs(int v)
{
    v = qBound(-1000, v, 1000);
    if (m_offsetMs == v)
        return;
    m_offsetMs = v;
    Q_EMIT changed();
    updateNeedsSave();
}

void AirplayKcm::setScreenFps(int v)
{
    v = v <= 30 ? 30 : 60;
    if (m_screenFps == v)
        return;
    m_screenFps = v;
    Q_EMIT changed();
    updateNeedsSave();
}

#include "airplaykcm.moc"
