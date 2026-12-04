// Photon Guide: the user guide (docs/guide in the repository) as a dossier.
// build-guide.py turns the Markdown into one JSON file at package build time;
// this window reads it and draws it with org.photon.ui, so the guide takes
// the active Look like every Photon app.
//
//   photon-guide               open it on the first chapter
//   photon-guide REF           open on a chapter: its number ("05"), its id
//                              ("05-secure-boot", with "#section"), its name
//                              ("secure-boot") or the Control Center page it
//                              belongs to ("kcm_photon_looks")
//   photon-guide --list        print the chapters and their sections
#include "app.h"

#include <QApplication>
#include <QCommandLineParser>
#include <QFile>
#include <QIcon>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QTextStream>
#include <QWindow>

#include <KDBusService>

using namespace Qt::Literals::StringLiterals;

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    app.setApplicationName(u"photon-guide"_s);
    app.setOrganizationDomain(u"photon.org"_s);
    app.setApplicationDisplayName(u"Guide"_s);
    app.setDesktopFileName(u"org.photon.Guide"_s);
    app.setWindowIcon(QIcon::fromTheme(u"help-contents"_s));

    QCommandLineParser parser;
    parser.setApplicationDescription(u"Photon Orchestrator's user guide."_s);
    parser.addHelpOption();
    parser.addOption({u"list"_s, u"Print the chapters and their sections, and exit."_s});
    parser.addPositionalArgument(u"chapter"_s, u"Open on this chapter (number, id, name or Control Center page)."_s);
    parser.process(app);

    const QString path = qEnvironmentVariable("PHOTON_GUIDE", u"/usr/share/photon/guide/guide.json"_s);
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) {
        QTextStream(stderr) << "photon-guide: cannot read " << path << "\n";
        return 1;
    }
    const QJsonObject guide = QJsonDocument::fromJson(f.readAll()).object();
    if (parser.isSet(u"list"_s)) {
        QTextStream out(stdout);
        for (const QJsonValue &c : guide.value(u"chapters"_s).toArray()) {
            const QJsonObject o = c.toObject();
            out << o.value(u"id"_s).toString() << "  " << o.value(u"title"_s).toString() << "\n";
            for (const QJsonValue &s : o.value(u"sections"_s).toArray()) {
                const QString id = s.toObject().value(u"id"_s).toString();
                if (!id.isEmpty()) {
                    out << "    #" << id << "\n";
                }
            }
        }
        return 0;
    }

    const QString start = parser.positionalArguments().value(0);
    KDBusService service(KDBusService::Unique);

    App helper;
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(u"app"_s, &helper);
    engine.rootContext()->setContextProperty(u"guide"_s, guide.toVariantMap());
    engine.rootContext()->setContextProperty(u"startChapter"_s, start);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app, [] {
        QCoreApplication::exit(1);
    }, Qt::QueuedConnection);
    engine.load(QUrl(u"qrc:/guide/qml/Main.qml"_s));
    if (engine.rootObjects().isEmpty()) {
        return 1;
    }
    // A second "photon-guide REF" brings this window forward on that chapter.
    QObject::connect(&service, &KDBusService::activateRequested, &engine, [&engine](const QStringList &args, const QString &) {
        QObject *root = engine.rootObjects().constFirst();
        if (args.size() > 1) {
            QMetaObject::invokeMethod(root, "go", Q_ARG(QVariant, args.at(1)), Q_ARG(QVariant, true));
        }
        if (auto *w = qobject_cast<QWindow *>(root)) {
            w->show();
            w->raise();
            w->requestActivate();
        }
    });
    return app.exec();
}
