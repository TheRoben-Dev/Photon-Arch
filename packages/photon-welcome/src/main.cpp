// Photon Welcome: the first-login setup (PLAN, M9). A Qt Quick window drawn
// with org.photon.ui; each step calls Photon's command-line tools.
//
//   photon-welcome              open it
//   photon-welcome --first-run  open it unless it was finished before (autostart)
//   photon-welcome --step ID    open on one step (steam, music, peripherals, remote, computer)
#include "runner.h"

#include <QApplication>
#include <QCommandLineParser>
#include <QFile>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QWindow>

#include <KDBusService>

using namespace Qt::Literals::StringLiterals;

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    app.setApplicationName(u"photon-welcome"_s);
    app.setOrganizationDomain(u"photon.org"_s);
    app.setApplicationDisplayName(u"Welcome"_s);
    app.setDesktopFileName(u"org.photon.Welcome"_s);
    app.setWindowIcon(QIcon::fromTheme(u"org.photon.Welcome"_s, QIcon::fromTheme(u"start-here"_s)));

    QCommandLineParser parser;
    parser.setApplicationDescription(u"Set up Photon Orchestrator after the first login."_s);
    parser.addHelpOption();
    parser.addOption({u"first-run"_s, u"Open only if Welcome was not finished before."_s});
    parser.addOption({u"step"_s, u"Open on this step."_s, u"id"_s});
    parser.process(app);

    // Not at login once it was finished, and not in Photon's VM test (the
    // system credential photon.smoke), where it would cover the screenshots.
    if (parser.isSet(u"first-run"_s)
        && (QFile::exists(Runner::donePath()) || QFile::exists(u"/run/credentials/@system/photon.smoke"_s))) {
        return 0;
    }

    KDBusService service(KDBusService::Unique);

    Runner runner;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(u"runner"_s, &runner);
    engine.rootContext()->setContextProperty(u"startStep"_s, parser.value(u"step"_s));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] {
        QCoreApplication::exit(1);
    }, Qt::QueuedConnection);
    engine.load(QUrl(u"qrc:/welcome/qml/Main.qml"_s));
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }
    QObject::connect(&service, &KDBusService::activateRequested, &engine, [&engine](const QStringList &, const QString &) {
        if (auto *w = qobject_cast<QWindow *>(engine.rootObjects().constFirst())) {
            w->show();
            w->raise();
            w->requestActivate();
        }
    });
    return app.exec();
}
