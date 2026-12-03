// photon-lockkeys: Photon's Caps Lock and Num Lock indicator.
//
// A small dossier strip at the bottom centre of the active screen, shown for
// a moment when a lock key turns on or off. It is drawn on the layer-shell
// overlay layer with no keyboard interactivity and no input region, so it can
// never take focus or swallow a key press: typing carries on underneath.
//
// The lock state comes from KModifierKeyInfo, which on Wayland reads KWin's
// org_kde_kwin_keystate protocol (a restricted interface, granted through
// X-KDE-Wayland-Interfaces in org.photon.lockkeys.desktop). It covers every
// keyboard, not only the one an app happens to watch.
//
// OpenLogi draws its own lock-key popup as an ordinary window, which KWin
// focuses, and that is what blocked typing. The first time this runs with
// OpenLogi's config present it turns that popup off (photon-lockkeys-openlogi,
// once; a user who turns it back on in OpenLogi keeps it).
//
// photonrc [LockKeys] Indicator=false turns this indicator off.
//
//   photon-lockkeys [--show caps|num on|off]   (--show: draw once and exit, for tests)

#include <KConfigGroup>
#include <KModifierKeyInfo>
#include <KSharedConfig>
#include <LayerShellQt/Window>

#include <QGuiApplication>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QStandardPaths>
#include <QTimer>
#include <QUrl>
#include <QWindow>

namespace
{
bool indicatorEnabled()
{
    return KSharedConfig::openConfig(QStringLiteral("photonrc"))->group(QStringLiteral("LockKeys")).readEntry("Indicator", true);
}

// Turn OpenLogi's own popup off once, if OpenLogi has a config yet. The helper
// records in photonrc when it is done, so this is a no-op after that.
void quietOpenLogi()
{
    auto rc = KSharedConfig::openConfig(QStringLiteral("photonrc"));
    rc->reparseConfiguration();
    if (rc->group(QStringLiteral("LockKeys")).readEntry("OpenLogiQuieted", false)) {
        return;
    }
    QProcess::startDetached(QStringLiteral("/usr/lib/photon/photon-lockkeys-openlogi"), {});
}
}

class LockKeys : public QObject
{
    Q_OBJECT
public:
    explicit LockKeys(QObject *parent = nullptr)
        : QObject(parent)
    {
        connect(&m_info, &KModifierKeyInfo::keyLocked, this, [this](Qt::Key key, bool on) {
            QString name;
            if (key == Qt::Key_CapsLock) {
                name = QStringLiteral("caps");
            } else if (key == Qt::Key_NumLock) {
                name = QStringLiteral("num");
            } else {
                return;
            }
            // One line in the journal per change: the install test reads it.
            qInfo("photon-lockkeys: %s %s", qPrintable(name), on ? "on" : "off");
            quietOpenLogi();
            Q_EMIT changed(name, on);
        });
    }

Q_SIGNALS:
    void changed(const QString &key, bool on);

private:
    KModifierKeyInfo m_info;
};

int main(int argc, char **argv)
{
    qputenv("QT_QPA_PLATFORM", "wayland");
    qputenv("QT_WAYLAND_SHELL_INTEGRATION", "layer-shell");
    qputenv("QT_FORCE_STDERR_LOGGING", "1");

    QGuiApplication app(argc, argv);
    QGuiApplication::setDesktopFileName(QStringLiteral("org.photon.lockkeys"));
    QGuiApplication::setQuitOnLastWindowClosed(false);

    const QStringList args = app.arguments();
    const int show = args.indexOf(QStringLiteral("--show"));
    if (show < 0 && !indicatorEnabled()) {
        return 0;
    }
    if (show < 0) {
        quietOpenLogi();
    }

    LockKeys keys;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("lockKeys"), &keys);
    // How long the strip stays: 1.5 s; longer for --show, so a test can see it.
    engine.rootContext()->setContextProperty(QStringLiteral("holdMs"), show >= 0 ? 6000 : 1500);
    engine.load(QUrl::fromLocalFile(QStringLiteral("/usr/share/photon/lockkeys/LockKeys.qml")));
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }
    auto *window = qobject_cast<QWindow *>(engine.rootObjects().constFirst());
    if (!window) {
        return 1;
    }
    // Never input: no focus, no clicks, nothing a key press could land in.
    window->setFlags(window->flags() | Qt::WindowTransparentForInput | Qt::WindowDoesNotAcceptFocus);
    if (auto *layer = LayerShellQt::Window::get(window)) {
        layer->setScope(QStringLiteral("photon-lockkeys"));
        layer->setLayer(LayerShellQt::Window::LayerOverlay);
        layer->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityNone);
        layer->setAnchors(LayerShellQt::Window::AnchorBottom);
        // 0, not -1: keep clear of the panel's exclusive zone, so the margin
        // is measured from the panel's top edge.
        layer->setExclusiveZone(0);
        layer->setMargins(QMargins(0, 0, 0, 24));
        layer->setActivateOnShow(false);
        layer->setScreenConfiguration(LayerShellQt::Window::ScreenFromCompositor);
    }

    if (show >= 0) {
        const QString key = args.value(show + 1, QStringLiteral("caps"));
        const bool on = args.value(show + 2, QStringLiteral("on")) == QStringLiteral("on");
        QTimer::singleShot(200, &keys, [&keys, key, on] {
            Q_EMIT keys.changed(key, on);
        });
        QTimer::singleShot(7000, &app, &QCoreApplication::quit);
    }
    return QGuiApplication::exec();
}

#include "main.moc"
