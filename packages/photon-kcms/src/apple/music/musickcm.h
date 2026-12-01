// Apple Music page (D-25): Cider (paid, recommended, from Flathub; Photon does
// not ship it) and Sidra (free, in Photon's repository).
#pragma once

#include <KQuickConfigModule>

class MusicKcm : public KQuickConfigModule
{
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY stateChanged)
    Q_PROPERTY(QString error READ error NOTIFY stateChanged)
    Q_PROPERTY(bool flatpak READ flatpak NOTIFY stateChanged)
    Q_PROPERTY(bool cider READ cider NOTIFY stateChanged)
    Q_PROPERTY(bool sidra READ sidra NOTIFY stateChanged)
    Q_PROPERTY(QString busyApp READ busyApp NOTIFY stateChanged)

public:
    MusicKcm(QObject *parent, const KPluginMetaData &data);

    bool busy() const { return m_busy; }
    QString error() const { return m_error; }
    bool flatpak() const { return m_flatpak; }
    bool cider() const { return m_cider; }
    bool sidra() const { return m_sidra; }
    QString busyApp() const { return m_busyApp; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void install(const QString &app);
    Q_INVOKABLE void open(const QString &app);

public Q_SLOTS:
    void load() override;

Q_SIGNALS:
    void stateChanged();

private:
    bool m_busy = false, m_flatpak = false, m_cider = false, m_sidra = false;
    QString m_error, m_busyApp;
};
