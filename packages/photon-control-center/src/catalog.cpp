#include "catalog.h"

#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSet>
#include <QStandardPaths>
#include <QTextStream>

#include <algorithm>

using namespace Qt::Literals::StringLiterals;

namespace
{
// Every place a Control Center data file can come from, most important first:
// $PHOTON_CC_DATA (tests), then the XDG data dirs.
QStringList dataDirs(const QString &sub)
{
    QStringList dirs;
    const QString env = qEnvironmentVariable("PHOTON_CC_DATA");
    if (!env.isEmpty()) {
        dirs << env + u'/' + sub;
    }
    dirs << QStandardPaths::locateAll(QStandardPaths::GenericDataLocation, u"photon/control-center/"_s + sub, QStandardPaths::LocateDirectory);
    return dirs;
}

QString dataFile(const QString &name)
{
    const QString env = qEnvironmentVariable("PHOTON_CC_DATA");
    if (!env.isEmpty() && QFile::exists(env + u'/' + name)) {
        return env + u'/' + name;
    }
    return QStandardPaths::locate(QStandardPaths::GenericDataLocation, u"photon/control-center/"_s + name);
}

QJsonObject readJson(const QString &path)
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) {
        return {};
    }
    return QJsonDocument::fromJson(f.readAll()).object();
}

// The [Desktop Entry] group of a .desktop file as key -> value.
QHash<QString, QString> readDesktopEntry(const QString &path)
{
    QHash<QString, QString> out;
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return out;
    }
    QTextStream in(&f);
    bool inEntry = false;
    while (!in.atEnd()) {
        const QString line = in.readLine().trimmed();
        if (line.startsWith(u'[')) {
            inEntry = (line == u"[Desktop Entry]"_s);
            continue;
        }
        if (!inEntry || line.isEmpty() || line.startsWith(u'#')) {
            continue;
        }
        const int eq = line.indexOf(u'=');
        if (eq > 0) {
            out.insert(line.left(eq).trimmed(), line.mid(eq + 1).trimmed());
        }
    }
    return out;
}

bool shownOnThisPlatform(const KPluginMetaData &md)
{
    const QStringList only = md.value(u"X-KDE-OnlyShowOnQtPlatforms"_s, QStringList());
    return only.isEmpty() || only.contains(QGuiApplication::platformName());
}
} // namespace

void Catalog::load()
{
    m_sections.clear();
    m_pages.clear();
    loadSections();
    loadCategoryMap();
    loadKdeCategories();

    QList<KPluginMetaData> plugins = KPluginMetaData::findPlugins(u"plasma/kcms/systemsettings"_s);
    plugins << KPluginMetaData::findPlugins(u"plasma/kcms/systemsettings_qwidgets"_s);
    // kinfocenter pages are only shown when Photon places them (About).
    const QList<KPluginMetaData> info = KPluginMetaData::findPlugins(u"plasma/kcms/kinfocenter"_s);

    QSet<QString> seen;
    auto add = [&](const KPluginMetaData &md, bool fromInfoCenter) {
        const QString id = md.pluginId();
        if (id.isEmpty() || seen.contains(id) || m_hiddenPages.contains(id) || !shownOnThisPlatform(md)) {
            return;
        }
        CcPage p;
        p.id = id;
        p.name = md.name();
        p.description = md.description();
        p.icon = md.iconName();
        p.category = md.value(u"X-KDE-System-Settings-Parent-Category"_s);
        p.photon = !md.value(u"X-Photon-Section"_s).isEmpty();
        p.order = md.value(u"X-Photon-Order"_s, md.value(u"X-KDE-Weight"_s, 500));
        p.keywords = md.value(u"X-KDE-Keywords"_s).split(u',', Qt::SkipEmptyParts);
        for (QString &k : p.keywords) {
            k = k.trimmed();
        }
        p.metaData = md;
        if (m_pageToSection.contains(id)) {
            p.section = m_pageToSection.value(id);
        } else if (p.photon) {
            p.section = md.value(u"X-Photon-Section"_s);
        } else if (fromInfoCenter || p.category.isEmpty()) {
            return; // sub-pages and info pages System Settings does not list either
        } else {
            p.section = sectionForCategory(p.category);
        }
        if (!section(p.section)) {
            p.section = m_fallbackSection;
        }
        seen.insert(id);
        m_pages << p;
    };
    for (const KPluginMetaData &md : std::as_const(plugins)) {
        add(md, false);
    }
    for (const KPluginMetaData &md : info) {
        add(md, true);
    }

    std::stable_sort(m_pages.begin(), m_pages.end(), [](const CcPage &a, const CcPage &b) {
        // Photon's own pages first in a section, then by weight, then by name.
        if (a.photon != b.photon) {
            return a.photon;
        }
        if (a.order != b.order) {
            return a.order < b.order;
        }
        return a.name.localeAwareCompare(b.name) < 0;
    });

    // Drop sections nothing lands in, except the overview.
    QList<CcSection> kept;
    for (const CcSection &s : std::as_const(m_sections)) {
        if (s.id == u"overview"_s || !pagesIn(s.id).isEmpty()) {
            kept << s;
        }
    }
    m_sections = kept;
}

void Catalog::loadSections()
{
    QHash<QString, CcSection> byId;
    // Later directories are less important: the first file for an id wins.
    for (const QString &dir : dataDirs(u"sections"_s)) {
        const QStringList files = QDir(dir).entryList({u"*.json"_s}, QDir::Files);
        for (const QString &file : files) {
            const QString id = file.chopped(5);
            if (byId.contains(id)) {
                continue;
            }
            const QJsonObject o = readJson(dir + u'/' + file);
            if (o.value(u"title"_s).toString().isEmpty()) {
                continue;
            }
            CcSection s;
            s.id = id;
            s.title = o.value(u"title"_s).toString();
            s.icon = o.value(u"icon"_s).toString(u"preferences-system"_s);
            s.order = o.value(u"order"_s).toInt(500);
            byId.insert(id, s);
        }
    }
    m_sections = byId.values();
    std::sort(m_sections.begin(), m_sections.end(), [](const CcSection &a, const CcSection &b) {
        return a.order != b.order ? a.order < b.order : a.id < b.id;
    });
}

void Catalog::loadCategoryMap()
{
    m_categoryToSection.clear();
    m_pageToSection.clear();
    m_hiddenPages.clear();
    const QJsonObject o = readJson(dataFile(u"kde-categories.json"_s));
    const QJsonObject cats = o.value(u"categories"_s).toObject();
    for (auto it = cats.begin(); it != cats.end(); ++it) {
        m_categoryToSection.insert(it.key(), it.value().toString());
    }
    const QJsonObject pages = o.value(u"pages"_s).toObject();
    for (auto it = pages.begin(); it != pages.end(); ++it) {
        m_pageToSection.insert(it.key(), it.value().toString());
    }
    const QJsonArray hidden = o.value(u"hidden"_s).toArray();
    for (const QJsonValue &v : hidden) {
        m_hiddenPages << v.toString();
    }
    m_fallbackSection = o.value(u"fallback"_s).toString(u"system"_s);
}

void Catalog::loadKdeCategories()
{
    m_categoryParent.clear();
    m_categoryWeight.clear();
    const QStringList dirs = QStandardPaths::locateAll(QStandardPaths::GenericDataLocation, u"systemsettings/categories"_s, QStandardPaths::LocateDirectory);
    for (const QString &dir : dirs) {
        const QStringList files = QDir(dir).entryList({u"*.desktop"_s}, QDir::Files);
        for (const QString &file : files) {
            const auto entry = readDesktopEntry(dir + u'/' + file);
            const QString id = entry.value(u"X-KDE-System-Settings-Category"_s);
            if (id.isEmpty() || m_categoryParent.contains(id)) {
                continue;
            }
            m_categoryParent.insert(id, entry.value(u"X-KDE-System-Settings-Parent-Category"_s));
            m_categoryWeight.insert(id, entry.value(u"X-KDE-Weight"_s).toInt());
        }
    }
}

QString Catalog::sectionForCategory(const QString &category) const
{
    QString c = category;
    for (int depth = 0; depth < 8 && !c.isEmpty(); ++depth) {
        if (m_categoryToSection.contains(c)) {
            return m_categoryToSection.value(c);
        }
        c = m_categoryParent.value(c);
    }
    return m_fallbackSection;
}

QList<CcPage> Catalog::pagesIn(const QString &sectionId) const
{
    QList<CcPage> out;
    for (const CcPage &p : m_pages) {
        if (p.section == sectionId) {
            out << p;
        }
    }
    return out;
}

const CcPage *Catalog::page(const QString &id) const
{
    for (const CcPage &p : m_pages) {
        if (p.id == id) {
            return &p;
        }
    }
    return nullptr;
}

const CcSection *Catalog::section(const QString &id) const
{
    for (const CcSection &s : m_sections) {
        if (s.id == id) {
            return &s;
        }
    }
    return nullptr;
}

QVariantList Catalog::toVariant() const
{
    QVariantList out;
    for (const CcSection &s : m_sections) {
        QVariantList pages;
        for (const CcPage &p : pagesIn(s.id)) {
            pages << QVariantMap{
                {u"id"_s, p.id},
                {u"name"_s, p.name},
                {u"description"_s, p.description},
                {u"icon"_s, p.icon},
                {u"keywords"_s, p.keywords.join(u' ')},
                {u"photon"_s, p.photon},
            };
        }
        out << QVariantMap{
            {u"id"_s, s.id},
            {u"title"_s, s.title},
            {u"icon"_s, s.icon},
            {u"pages"_s, pages},
        };
    }
    return out;
}
