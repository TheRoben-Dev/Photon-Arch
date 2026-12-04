// photon-curtain-view: the window of Photon's power animations (D-40).
//
// Loads photon-theme's Curtain.qml, as the qml tool would, and adds the one
// thing that tool cannot do: it asks KWin to keep the scene's windows above
// the lock screen (the kde_lockscreen_overlay_v1 protocol). Without that the
// sleep and wake scenes are hidden the moment Plasma locks the screen for
// sleep, which is what happens on a real computer.
//
// The protocol is one request with one argument, so it is spoken here with
// libwayland directly rather than through generated code.
//
//   photon-curtain-view scene=login|wake|sleep|shutdown [go=FILE] [freeze=SECONDS]

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>
#include <QWindow>
#include <qpa/qplatformnativeinterface.h>

#include <cstring>
#include <wayland-client.h>

namespace
{
const wl_interface *s_allowTypes[] = {&wl_surface_interface};
const wl_message s_requests[] = {
    {"allow", "o", s_allowTypes},
    {"destroy", "", s_allowTypes},
};
const wl_interface s_overlayInterface = {"kde_lockscreen_overlay_v1", 1, 2, s_requests, 0, nullptr};

struct Found {
    uint32_t name = 0;
};

void registryGlobal(void *data, wl_registry *, uint32_t name, const char *interface, uint32_t)
{
    if (std::strcmp(interface, "kde_lockscreen_overlay_v1") == 0) {
        static_cast<Found *>(data)->name = name;
    }
}

void registryGlobalRemove(void *, wl_registry *, uint32_t)
{
}

const wl_registry_listener s_registryListener = {registryGlobal, registryGlobalRemove};
}

class LockOverlay : public QObject
{
    Q_OBJECT
public:
    explicit LockOverlay(QObject *parent = nullptr)
        : QObject(parent)
    {
        auto *wayland = qGuiApp->nativeInterface<QNativeInterface::QWaylandApplication>();
        m_display = wayland ? wayland->display() : nullptr;
        if (!m_display) {
            return;
        }
        // Our own look at the registry, on a queue of its own so that it does
        // not take events away from Qt.
        wl_event_queue *queue = wl_display_create_queue(m_display);
        auto *wrapper = static_cast<wl_display *>(wl_proxy_create_wrapper(m_display));
        wl_proxy_set_queue(reinterpret_cast<wl_proxy *>(wrapper), queue);
        wl_registry *registry = wl_display_get_registry(wrapper);
        wl_proxy_wrapper_destroy(wrapper);
        Found found;
        wl_registry_add_listener(registry, &s_registryListener, &found);
        wl_display_roundtrip_queue(m_display, queue);
        if (found.name != 0) {
            m_overlay = static_cast<wl_proxy *>(wl_registry_bind(registry, found.name, &s_overlayInterface, 1));
        }
        wl_registry_destroy(registry);
        // The queue stays: the bound object belongs to it. It never gets events.
    }

    // True when KWin offers the protocol to this program.
    Q_INVOKABLE bool available() const
    {
        return m_overlay != nullptr;
    }

    // Call right after the window became visible, before its first frame:
    // the protocol only takes a surface that has no picture yet.
    Q_INVOKABLE bool allow(QObject *object)
    {
        auto *window = qobject_cast<QWindow *>(object);
        if (!m_overlay || !window || !window->handle()) {
            return false;
        }
        auto *surface = static_cast<wl_surface *>(
            qGuiApp->platformNativeInterface()->nativeResourceForWindow(QByteArrayLiteral("surface"), window));
        if (!surface) {
            return false;
        }
        wl_proxy_marshal_flags(m_overlay, 0, nullptr, wl_proxy_get_version(m_overlay), 0, surface);
        wl_display_flush(m_display);
        return true;
    }

private:
    wl_display *m_display = nullptr;
    wl_proxy *m_overlay = nullptr;
};

int main(int argc, char **argv)
{
    qputenv("QT_QPA_PLATFORM", "wayland");
    qputenv("QT_WAYLAND_SHELL_INTEGRATION", "layer-shell");
    qputenv("QT_FORCE_STDERR_LOGGING", "1"); // photon-curtain reads the scene's marks from our output
    qputenv("QML_XHR_ALLOW_FILE_READ", "1"); // the scene reads its "go" file

    QGuiApplication app(argc, argv);
    QGuiApplication::setDesktopFileName(QStringLiteral("org.photon.curtain"));
    QGuiApplication::setQuitOnLastWindowClosed(false);

    LockOverlay overlay;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("lockOverlay"), &overlay);
    engine.load(QUrl::fromLocalFile(QStringLiteral("/usr/share/photon/curtain/Curtain.qml")));
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }
    return QGuiApplication::exec();
}

#include "main.moc"
