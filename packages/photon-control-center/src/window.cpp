#include "window.h"

#include "runner.h"

#include <KCModule>
#include <KCModuleLoader>
#include <KLocalizedString>

#include <QCloseEvent>
#include <QColor>
#include <QDialogButtonBox>
#include <QHBoxLayout>
#include <QIcon>
#include <QMessageBox>
#include <QPushButton>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickImageProvider>
#include <QQuickWidget>
#include <QScrollArea>
#include <QStackedWidget>
#include <QUrl>
#include <QVBoxLayout>

using namespace Qt::Literals::StringLiterals;

namespace
{
const QColor kBackground(0x07, 0x08, 0x0B); // Nightgrid bg-0

// "image://icon/NAME": an icon from the desktop's icon theme (Photon's).
class IconProvider : public QQuickImageProvider
{
public:
    IconProvider()
        : QQuickImageProvider(QQuickImageProvider::Pixmap)
    {
    }
    QPixmap requestPixmap(const QString &id, QSize *size, const QSize &requested) override
    {
        const int edge = requested.isValid() && requested.width() > 0 ? requested.width() : 32;
        const QPixmap pm = QIcon::fromTheme(id).pixmap(edge, edge);
        if (size) {
            *size = pm.size();
        }
        return pm;
    }
};
}

Window::Window(Catalog *catalog, QWidget *parent)
    : QMainWindow(parent)
    , m_catalog(catalog)
    , m_catalogVariant(catalog->toVariant())
    , m_runner(new Runner(this))
    , m_kcmEngine(std::make_shared<QQmlEngine>())
{
    setWindowTitle(i18n("Control Center"));
    setWindowIcon(QIcon::fromTheme(u"org.photon.ControlCenter"_s, QIcon::fromTheme(u"preferences-system"_s)));
    setMinimumSize(900, 600);
    resize(1240, 820);

    auto *central = new QWidget(this);
    auto *row = new QHBoxLayout(central);
    row->setContentsMargins(0, 0, 0, 0);
    row->setSpacing(0);

    m_sidebar = makeQuick(u"qrc:/cc/qml/Sidebar.qml"_s);
    m_sidebar->setFixedWidth(300);
    row->addWidget(m_sidebar);

    m_stack = new QStackedWidget(central);
    row->addWidget(m_stack, 1);

    m_overview = makeQuick(u"qrc:/cc/qml/Overview.qml"_s);
    m_stack->addWidget(m_overview);

    // One settings page at a time: a scroll area (made per page, as
    // KCMultiDialog does) and Apply / Reset / Defaults under it.
    m_pageHost = new QWidget(m_stack);
    auto *col = new QVBoxLayout(m_pageHost);
    col->setContentsMargins(0, 0, 0, 0);
    col->setSpacing(0);
    m_buttons = new QDialogButtonBox(QDialogButtonBox::RestoreDefaults | QDialogButtonBox::Reset | QDialogButtonBox::Apply, m_pageHost);
    m_buttons->setContentsMargins(12, 8, 12, 8);
    col->addWidget(m_buttons);
    m_stack->addWidget(m_pageHost);

    connect(m_buttons->button(QDialogButtonBox::Apply), &QAbstractButton::clicked, this, [this] {
        if (m_module) {
            m_module->save();
            updateButtons();
        }
    });
    connect(m_buttons->button(QDialogButtonBox::Reset), &QAbstractButton::clicked, this, [this] {
        if (m_module) {
            m_module->load();
            updateButtons();
        }
    });
    connect(m_buttons->button(QDialogButtonBox::RestoreDefaults), &QAbstractButton::clicked, this, [this] {
        if (m_module) {
            m_module->defaults();
            updateButtons();
        }
    });

    setCentralWidget(central);
    open(u"overview"_s);
}

Window::~Window()
{
    delete m_scroll;
    delete m_module.data();
}

// Drop the page that was open. The page's widget must go before its module:
// a QML page's widget asks its module for its size, and KCModule does not
// delete its widget. Deleting the module first left the widget (in a scroll
// area waiting for deleteLater) pointing at freed memory, and the next layout
// pass crashed in KCMUtils (Roben, 2026-12-01: "Users", AirPlay and others).
void Window::dropPage()
{
    if (m_scroll) {
        m_scroll->hide();
        m_pageHost->layout()->removeWidget(m_scroll);
        // Later, not now: this can run from a click inside the page itself.
        // Both are deleted in this order when control returns to the loop.
        m_scroll->deleteLater();
        m_scroll = nullptr;
    }
    if (m_module) {
        m_module->deleteLater();
        m_module = nullptr;
    }
}

QQuickWidget *Window::makeQuick(const QString &qml)
{
    auto *w = new QQuickWidget(this);
    w->setResizeMode(QQuickWidget::SizeRootObjectToView);
    w->setClearColor(kBackground);
    w->engine()->addImageProvider(u"icon"_s, new IconProvider);
    w->rootContext()->setContextProperty(u"cc"_s, this);
    w->rootContext()->setContextProperty(u"runner"_s, m_runner);
    w->setSource(QUrl(qml));
    return w;
}

QString Window::currentSection() const
{
    if (m_current == u"overview"_s) {
        return m_current;
    }
    const CcPage *p = m_catalog->page(m_current);
    return p ? p->section : QString();
}

QString Window::sectionTitle(const QString &sectionId) const
{
    const CcSection *s = m_catalog->section(sectionId);
    return s ? s->title : QString();
}

bool Window::open(const QString &id)
{
    QString target = id;
    if (target != u"overview"_s && !m_catalog->page(target)) {
        // A section id opens its first page.
        const QList<CcPage> pages = m_catalog->pagesIn(target);
        if (pages.isEmpty()) {
            return false;
        }
        target = pages.first().id;
    }
    if (target == m_current) {
        return true;
    }
    if (!confirmLeave()) {
        return false;
    }

    dropPage();

    m_current = target;
    if (target == u"overview"_s) {
        m_stack->setCurrentWidget(m_overview);
        setWindowTitle(i18n("Control Center"));
    } else {
        showModule(*m_catalog->page(target));
    }
    Q_EMIT currentChanged();
    return true;
}

void Window::showModule(const CcPage &page)
{
    m_scroll = new QScrollArea(m_pageHost);
    m_scroll->setWidgetResizable(true);
    m_scroll->setFrameStyle(QFrame::NoFrame);
    m_scroll->viewport()->setAutoFillBackground(false);

    KCModule *kcm = KCModuleLoader::loadModule(page.metaData, m_scroll, {}, m_kcmEngine);
    m_module = kcm;
    m_scroll->setWidget(kcm->widget());
    static_cast<QVBoxLayout *>(m_pageHost->layout())->insertWidget(0, m_scroll, 1);

    connect(kcm, &KCModule::needsSaveChanged, this, &Window::updateButtons);
    connect(kcm, &KCModule::representsDefaultsChanged, this, &Window::updateButtons);
    connect(kcm, &KCModule::buttonsChanged, this, &Window::updateButtons);
    kcm->load();

    m_stack->setCurrentWidget(m_pageHost);
    setWindowTitle(i18nc("window title: page name - app", "%1 - Control Center", page.name));
    updateButtons();
    kcm->widget()->setFocus(Qt::OtherFocusReason);
}

void Window::updateButtons()
{
    if (!m_module) {
        m_buttons->setVisible(false);
        return;
    }
    const auto buttons = m_module->buttons();
    const bool apply = buttons.testFlag(KCModule::Apply);
    const bool defaults = buttons.testFlag(KCModule::Default);
    m_buttons->setVisible(apply || defaults);
    m_buttons->button(QDialogButtonBox::Apply)->setVisible(apply);
    m_buttons->button(QDialogButtonBox::Reset)->setVisible(apply);
    m_buttons->button(QDialogButtonBox::RestoreDefaults)->setVisible(defaults);
    m_buttons->button(QDialogButtonBox::Apply)->setEnabled(m_module->needsSave());
    m_buttons->button(QDialogButtonBox::Reset)->setEnabled(m_module->needsSave());
    m_buttons->button(QDialogButtonBox::RestoreDefaults)->setEnabled(!m_module->representsDefaults());
}

bool Window::confirmLeave()
{
    if (!m_module || !m_module->needsSave()) {
        return true;
    }
    const auto answer = QMessageBox::question(this,
                                              i18n("Unsaved changes"),
                                              i18n("The settings on this page have changed. Apply them before leaving?"),
                                              QMessageBox::Apply | QMessageBox::Discard | QMessageBox::Cancel,
                                              QMessageBox::Apply);
    if (answer == QMessageBox::Cancel) {
        return false;
    }
    if (answer == QMessageBox::Apply) {
        m_module->save();
    }
    return true;
}

void Window::closeEvent(QCloseEvent *event)
{
    if (!confirmLeave()) {
        event->ignore();
        return;
    }
    QMainWindow::closeEvent(event);
}
