#include "keyboardkcm.h"

#include <KLocalizedString>
#include <KPluginFactory>
#include <QJsonArray>
#include <QJsonDocument>
#include <QProcess>
#include <QTimer>

K_PLUGIN_CLASS_WITH_JSON(KeyboardKcm, "kcm_photon_apple_keyboard.json")

static const QString Cli = QStringLiteral("photon-apple");

KeyboardKcm::KeyboardKcm(QObject *parent, const KPluginMetaData &data)
    : KQuickConfigModule(parent, data)
{
    setButtons(Apply | Default);
    // Devices come and go (Bluetooth), and batteries drain: keep the list fresh.
    auto *timer = new QTimer(this);
    timer->setInterval(5000);
    connect(timer, &QTimer::timeout, this, &KeyboardKcm::refresh);
    timer->start();
}

bool KeyboardKcm::run(const QStringList &args, QByteArray *out, int timeoutMs)
{
    QProcess p;
    p.start(Cli, args);
    if (!p.waitForFinished(timeoutMs) || p.exitStatus() != QProcess::NormalExit || p.exitCode() != 0) {
        const QString err = QString::fromUtf8(p.readAllStandardError()).trimmed();
        if (p.exitCode() == 126)
            m_error = i18n("Not changed: the password was not given.");
        else
            m_error = err.isEmpty() ? i18n("photon-apple %1 failed", args.join(QLatin1Char(' '))) : err;
        Q_EMIT stateChanged();
        return false;
    }
    if (out)
        *out = p.readAllStandardOutput();
    return true;
}

static int toInt(const QJsonValue &v, int fallback)
{
    bool ok = false;
    const int i = v.toString().toInt(&ok);
    return ok ? i : fallback;
}

void KeyboardKcm::readStatus(bool settingsToo)
{
    QByteArray out;
    if (!run({QStringLiteral("status"), QStringLiteral("--json")}, &out))
        return;
    const QJsonObject o = QJsonDocument::fromJson(out).object();
    if (o.isEmpty()) {
        m_error = i18n("Could not read the Apple device status.");
        Q_EMIT stateChanged();
        return;
    }
    m_devices = o.value(QStringLiteral("devices")).toArray().toVariantList();
    m_driverLoaded = o.value(QStringLiteral("driverLoaded")).toBool();
    m_keydActive = o.value(QStringLiteral("keydActive")).toBool();
    Q_EMIT stateChanged();
    if (!settingsToo)
        return;
    const QJsonObject k = o.value(QStringLiteral("keyboard")).toObject();
    // Kernel defaults when the driver is not loaded: fnmode 3 (auto), no swap, ISO auto.
    m_savedFnmode = toInt(k.value(QStringLiteral("fnmode")), 3);
    m_savedSwap = toInt(k.value(QStringLiteral("swap_opt_cmd")), 0) == 1;
    m_savedIsoLayout = toInt(k.value(QStringLiteral("iso_layout")), -1);
    m_savedMac = o.value(QStringLiteral("macShortcuts")).toBool();
    m_savedSymbols = o.value(QStringLiteral("appleSymbols")).toBool();
    m_fnmode = m_savedFnmode;
    m_swapOptCmd = m_savedSwap;
    m_isoLayout = m_savedIsoLayout;
    m_macShortcuts = m_savedMac;
    m_appleSymbols = m_savedSymbols;
    Q_EMIT changed();
}

void KeyboardKcm::refresh()
{
    readStatus(false);
}

void KeyboardKcm::load()
{
    m_error.clear();
    readStatus(true);
    setNeedsSave(false);
    setRepresentsDefaults(isDefault());
}

void KeyboardKcm::save()
{
    m_error.clear();
    m_notice.clear();
    QStringList kb;
    if (m_fnmode != m_savedFnmode)
        kb << QStringLiteral("fnmode=%1").arg(m_fnmode);
    if (m_swapOptCmd != m_savedSwap)
        kb << QStringLiteral("swap_opt_cmd=%1").arg(m_swapOptCmd ? 1 : 0);
    if (m_isoLayout != m_savedIsoLayout)
        kb << QStringLiteral("iso_layout=%1").arg(m_isoLayout);
    // The password prompt can take a while: allow a minute.
    if (!kb.isEmpty() && !run(QStringList{QStringLiteral("keyboard"), QStringLiteral("set")} + kb, nullptr, 60000))
        return;
    if (m_macShortcuts != m_savedMac
        && !run({QStringLiteral("mac-shortcuts"), m_macShortcuts ? QStringLiteral("on") : QStringLiteral("off")}, nullptr, 60000))
        return;
    if (m_appleSymbols != m_savedSymbols) {
        if (!run({QStringLiteral("symbols"), m_appleSymbols ? QStringLiteral("on") : QStringLiteral("off")}))
            return;
        m_notice = i18n("Apps that are already open show the new key symbols after they restart.");
    }
    load();
}

void KeyboardKcm::defaults()
{
    m_fnmode = 3;
    m_swapOptCmd = false;
    m_isoLayout = -1;
    m_macShortcuts = false;
    m_appleSymbols = false;
    Q_EMIT changed();
    updateNeedsSave();
}

bool KeyboardKcm::isDefault() const
{
    return m_fnmode == 3 && !m_swapOptCmd && m_isoLayout == -1 && !m_macShortcuts && !m_appleSymbols;
}

void KeyboardKcm::updateNeedsSave()
{
    setNeedsSave(m_fnmode != m_savedFnmode || m_swapOptCmd != m_savedSwap || m_isoLayout != m_savedIsoLayout || m_macShortcuts != m_savedMac
                 || m_appleSymbols != m_savedSymbols);
    setRepresentsDefaults(isDefault());
}

static bool hasKind(const QVariantList &devs, const QString &kind)
{
    for (const QVariant &d : devs) {
        if (d.toMap().value(QStringLiteral("kind")).toString() == kind)
            return true;
    }
    return false;
}

bool KeyboardKcm::hasKeyboard() const
{
    return hasKind(m_devices, QStringLiteral("keyboard"));
}

bool KeyboardKcm::hasTrackpad() const
{
    return hasKind(m_devices, QStringLiteral("trackpad"));
}

void KeyboardKcm::applyTrackpadDefaults()
{
    m_error.clear();
    if (run({QStringLiteral("trackpad"), QStringLiteral("defaults")}))
        m_notice = i18n("Tap to click, natural scrolling and two-finger right click are on.");
    Q_EMIT stateChanged();
}

#define SETTER(fn, member, type)                                                                                                                               \
    void KeyboardKcm::fn(type v)                                                                                                                               \
    {                                                                                                                                                          \
        if (member == v)                                                                                                                                       \
            return;                                                                                                                                            \
        member = v;                                                                                                                                            \
        Q_EMIT changed();                                                                                                                                      \
        updateNeedsSave();                                                                                                                                     \
    }
SETTER(setSwapOptCmd, m_swapOptCmd, bool)
SETTER(setMacShortcuts, m_macShortcuts, bool)
SETTER(setAppleSymbols, m_appleSymbols, bool)

void KeyboardKcm::setFnmode(int v)
{
    v = qBound(0, v, 3);
    if (m_fnmode == v)
        return;
    m_fnmode = v;
    Q_EMIT changed();
    updateNeedsSave();
}

void KeyboardKcm::setIsoLayout(int v)
{
    v = qBound(-1, v, 1);
    if (m_isoLayout == v)
        return;
    m_isoLayout = v;
    Q_EMIT changed();
    updateNeedsSave();
}

#include "keyboardkcm.moc"
