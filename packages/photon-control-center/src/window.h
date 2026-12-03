// The Control Center window: a Photon sidebar (QML, org.photon.ui) on the
// left, and on the right either the overview (QML) or one settings page (a
// KCM, Photon's or KDE's, loaded the way System Settings loads it).
#pragma once

#include "catalog.h"

#include <QMainWindow>
#include <QPointer>
#include <QVariantList>

#include <memory>

class KCModule;
class QDialogButtonBox;
class QQmlEngine;
class QQuickWidget;
class QScrollArea;
class QStackedWidget;
class QWidget;
class Runner;

class Window : public QMainWindow
{
    Q_OBJECT
    Q_PROPERTY(QVariantList catalog READ catalog NOTIFY catalogChanged)
    Q_PROPERTY(QString current READ current NOTIFY currentChanged)
    Q_PROPERTY(QString currentSection READ currentSection NOTIFY currentChanged)

public:
    explicit Window(Catalog *catalog, QWidget *parent = nullptr);
    ~Window() override;

    QVariantList catalog() const { return m_catalogVariant; }
    QString current() const { return m_current; }
    QString currentSection() const;

    // A page id (kcm_...), a section id (its first page), or "overview".
    Q_INVOKABLE bool open(const QString &id);
    Q_INVOKABLE QString sectionTitle(const QString &sectionId) const;

Q_SIGNALS:
    void catalogChanged();
    void currentChanged();

protected:
    void closeEvent(QCloseEvent *event) override;

private:
    bool confirmLeave();
    void showModule(const CcPage &page);
    void updateButtons();
    void dropPage();
    QQuickWidget *makeQuick(const QString &qml);

    Catalog *m_catalog;
    QVariantList m_catalogVariant;
    QString m_current;
    Runner *m_runner;
    QQuickWidget *m_sidebar = nullptr;
    QQuickWidget *m_overview = nullptr;
    QStackedWidget *m_stack = nullptr;
    QWidget *m_pageHost = nullptr;
    QScrollArea *m_scroll = nullptr;
    QDialogButtonBox *m_buttons = nullptr;
    QPointer<KCModule> m_module;
    std::shared_ptr<QQmlEngine> m_kcmEngine;
};
