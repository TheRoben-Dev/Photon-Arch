// Photon Control Center (D-24): every setting, Photon's and KDE's, in one app.
//
//   photon-control-center [PAGE|SECTION]   open (a running window is reused)
//   photon-control-center --list           print every page: section, id, name
//   photon-control-center --list-json      the same as JSON, with descriptions and keywords (photon-search reads it)
//   photon-control-center --check [ID...]  load each page off screen, report failures
#include "catalog.h"
#include "window.h"

#include <QElapsedTimer>
#include <QTextStream>
#include <KCModule>
#include <KCModuleLoader>
#include <KDBusService>
#include <KLocalizedString>

#include <QApplication>
#include <QCommandLineParser>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QIcon>
#include <QQmlEngine>
#include <QScrollArea>
#include <QTextStream>

#include <cstdio>
#include <memory>

using namespace Qt::Literals::StringLiterals;

namespace
{
int list(const Catalog &catalog)
{
    QTextStream out(stdout);
    for (const CcSection &s : catalog.sections()) {
        for (const CcPage &p : catalog.pagesIn(s.id)) {
            out << s.id << '\t' << p.id << '\t' << p.name << '\t' << (p.photon ? u"photon"_s : p.category) << '\n';
        }
    }
    return 0;
}

int listJson(const Catalog &catalog)
{
    QJsonArray pages;
    for (const CcSection &s : catalog.sections()) {
        for (const CcPage &p : catalog.pagesIn(s.id)) {
            pages.append(QJsonObject{
                {u"id"_s, p.id},
                {u"name"_s, p.name},
                {u"description"_s, p.description},
                {u"icon"_s, p.icon},
                {u"section"_s, s.id},
                {u"sectionTitle"_s, s.title},
                {u"keywords"_s, QJsonArray::fromStringList(p.keywords)},
            });
        }
    }
    QTextStream(stdout) << QJsonDocument(pages).toJson(QJsonDocument::Compact) << '\n';
    return 0;
}

// Loads each page the way the window does and prints "ok ID" or "FAIL ID: why".
int check(const Catalog &catalog, const QStringList &only)
{
    QTextStream out(stdout);
    auto engine = std::make_shared<QQmlEngine>();
    int failed = 0;
    for (const CcPage &p : catalog.pages()) {
        if (!only.isEmpty() && !only.contains(p.id)) {
            continue;
        }
        auto *host = new QScrollArea;
        KCModule *kcm = KCModuleLoader::loadModule(p.metaData, host, {}, engine);
        const bool error = qstrcmp(kcm->metaObject()->className(), "KCMError") == 0;
        if (error) {
            ++failed;
            out << "FAIL " << p.id << ": could not load (" << p.metaData.fileName() << ")\n";
        } else {
            host->setWidget(kcm->widget());
            kcm->load();
            out << "ok " << p.id << '\n';
        }
        out.flush();
        // Module, then its widget at once (see Window::dropPage).
        delete kcm;
        delete host;
    }
    out << failed << " page(s) failed\n";
    return failed ? 1 : 0;
}
} // namespace

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    KLocalizedString::setApplicationDomain(QByteArrayLiteral("photon-control-center"));
    app.setApplicationName(u"photon-control-center"_s);
    app.setOrganizationDomain(u"photon.org"_s);
    app.setApplicationDisplayName(i18n("Control Center"));
    app.setDesktopFileName(u"org.photon.ControlCenter"_s);
    app.setWindowIcon(QIcon::fromTheme(u"org.photon.ControlCenter"_s, QIcon::fromTheme(u"preferences-system"_s)));

    QCommandLineParser parser;
    parser.setApplicationDescription(i18n("Every setting of Photon Orchestrator in one place."));
    parser.addHelpOption();
    parser.addOption({u"list"_s, i18n("Print every page with its section and exit.")});
    parser.addOption({u"list-json"_s, i18n("Print every page as JSON, with its description and keywords, and exit.")});
    parser.addOption({u"check"_s, i18n("Load every page (or the given ones) and report the ones that fail.")});
    parser.addOption({u"cycle"_s, i18n("Open every page (or the given ones) in the window one after another, twice, then exit. A test.")});
    parser.addPositionalArgument(u"page"_s, i18n("A page (for example kcm_photon_airplay) or a section (for example updates)."), u"[page]"_s);
    parser.process(app);

    Catalog catalog;
    catalog.load();

    if (parser.isSet(u"list-json"_s)) {
        return listJson(catalog);
    }
    if (parser.isSet(u"list"_s)) {
        return list(catalog);
    }
    if (parser.isSet(u"check"_s)) {
        return check(catalog, parser.positionalArguments());
    }

    Window window(&catalog);
    const QStringList args = parser.positionalArguments();
    if (parser.isSet(u"cycle"_s)) {
        // Switches pages the way clicks do, with the event loop running in
        // between, so a page that is dropped is really deleted.
        QStringList ids = args;
        if (ids.isEmpty()) {
            for (const CcPage &p : catalog.pages()) {
                ids << p.id;
            }
        }
        const QStringList once = ids;
        ids << once << u"overview"_s;
        window.show();
        QTextStream out(stdout);
        for (const QString &id : std::as_const(ids)) {
            window.open(id);
            QElapsedTimer t;
            t.start();
            while (t.elapsed() < 300) {
                QCoreApplication::processEvents(QEventLoop::AllEvents, 50);
            }
            out << "opened " << id << '\n';
            out.flush();
        }
        out << "cycle done\n";
        return 0;
    }

    // One window per session: a second start hands its page to the first.
    KDBusService service(KDBusService::Unique);
    if (!args.isEmpty()) {
        window.open(args.first());
    }
    QObject::connect(&service, &KDBusService::activateRequested, &window, [&window](const QStringList &arguments, const QString &) {
        // arguments[0] is the program, as in argv.
        if (arguments.size() > 1 && !arguments.last().startsWith(u'-')) {
            window.open(arguments.last());
        }
        window.show();
        window.raise();
        window.activateWindow();
    });
    window.show();
    return app.exec();
}
