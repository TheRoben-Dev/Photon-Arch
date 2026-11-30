// Apple Music page (D-25): installs and opens Cider, a paid third-party
// Apple Music app, from Flathub. Photon does not ship Cider itself.
#pragma once

#include <KQuickConfigModule>

class MusicKcm : public KQuickConfigModule
{
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY stateChanged)
    Q_PROPERTY(QString error READ error NOTIFY stateChanged)
    Q_PROPERTY(bool flatpak READ flatpak NOTIFY stateChanged)
    Q_PROPERTY(bool installed READ installed NOTIFY stateChanged)

public:
    MusicKcm(QObject *parent, const KPluginMetaData &data);

    bool busy() const { return m_busy; }
    QString error() const { return m_error; }
    bool flatpak() const { return m_flatpak; }
    bool installed() const { return m_installed; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void install();
    Q_INVOKABLE void open();

public Q_SLOTS:
    void load() override;

Q_SIGNALS:
    void stateChanged();

private:
    bool m_busy = false, m_flatpak = false, m_installed = false;
    QString m_error;
};
