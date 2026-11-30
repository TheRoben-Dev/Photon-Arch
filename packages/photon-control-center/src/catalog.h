// What Control Center shows: Photon's sections, and every settings page
// (Photon's own KCMs and KDE's) sorted into them.
#pragma once

#include <KPluginMetaData>
#include <QHash>
#include <QList>
#include <QString>
#include <QStringList>
#include <QVariantList>

struct CcSection {
    QString id;
    QString title;
    QString icon;
    int order = 500;
};

struct CcPage {
    QString id;          // the KCM's plugin id, e.g. kcm_photon_airplay
    QString name;
    QString description;
    QString icon;
    QString section;     // Photon section id
    QString category;    // KDE's System Settings category, if any
    QStringList keywords;
    int order = 500;
    bool photon = false; // a Photon page (X-Photon-Section) rather than KDE's
    KPluginMetaData metaData;
};

class Catalog
{
public:
    void load();

    const QList<CcSection> &sections() const { return m_sections; }
    const QList<CcPage> &pages() const { return m_pages; }
    QList<CcPage> pagesIn(const QString &section) const;
    const CcPage *page(const QString &id) const;
    const CcSection *section(const QString &id) const;

    // For QML: [{id, title, icon, pages: [{id, name, description, icon, keywords, photon}]}]
    QVariantList toVariant() const;

private:
    void loadSections();
    void loadCategoryMap();
    void loadKdeCategories();
    QString sectionForCategory(const QString &category) const;

    QList<CcSection> m_sections;
    QList<CcPage> m_pages;
    QHash<QString, QString> m_categoryToSection; // from kde-categories.json
    QHash<QString, QString> m_pageToSection;     // per-page overrides
    QStringList m_hiddenPages;
    QHash<QString, QString> m_categoryParent;    // KDE category id -> parent id
    QHash<QString, int> m_categoryWeight;
    QString m_fallbackSection = QStringLiteral("system");
};
