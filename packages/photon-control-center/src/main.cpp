// Photon Control Center (D-24): every setting, Photon's and KDE's, in one app.
//
//   photon-control-center [PAGE|SECTION]   open (a running window is reused)
//   photon-control-center --list           print every page: section, id, name
//   photon-control-center --check [ID...]  load each page off screen, report failures
#include "catalog.h"
#include "window.h"

#include <KCModule>
#include <KCModuleLoader>
#include <KDBusService>
#include <KLocalizedString>

#include <QApplication>
#include <QCommandLineParser>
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
    parser.addOption({u"check"_s, i18n("Load every page (or the given ones) and report the ones that fail.")});
    parser.addPositionalArgument(u"page"_s, i18n("A page (for example kcm_photon_airplay) or a section (for example updates)."), u"[page]"_s);
    parser.process(app);

    Catalog catalog;
    catalog.load();

    if (parser.isSet(u"list"_s)) {
        return list(catalog);
    }
    if (parser.isSet(u"check"_s)) {
        return check(catalog, parser.positionalArguments());
    }

    // One window per session: a second start hands its page to the first.
    KDBusService service(KDBusService::Unique);

    Window window(&catalog);
    const QStringList args = parser.positionalArguments();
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
