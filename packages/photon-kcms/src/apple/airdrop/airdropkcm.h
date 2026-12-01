// AirDrop & File Sharing page (D-25). LocalSend for everyday use; AirDrop
// receiving through opendrop-rs as an experiment, only on a suitable adapter.
#pragma once

#include <KQuickConfigModule>
#include <QVariantList>

class AirdropKcm : public KQuickConfigModule
{
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY stateChanged)
    Q_PROPERTY(QString busyText READ busyText NOTIFY stateChanged)
    Q_PROPERTY(QString error READ error NOTIFY stateChanged)
    Q_PROPERTY(bool flatpak READ flatpak NOTIFY stateChanged)
    Q_PROPERTY(bool localsend READ localsend NOTIFY stateChanged)
    Q_PROPERTY(QVariantList adapters READ adapters NOTIFY stateChanged)
    Q_PROPERTY(QString onlineVia READ onlineVia NOTIFY stateChanged)
    Q_PROPERTY(bool running READ running NOTIFY stateChanged)
    Q_PROPERTY(bool receiving READ receiving NOTIFY stateChanged)
    Q_PROPERTY(QString folder READ folder NOTIFY stateChanged)

public:
    AirdropKcm(QObject *parent, const KPluginMetaData &data);

    bool busy() const { return m_busy; }
    QString busyText() const { return m_busyText; }
    QString error() const { return m_error; }
    bool flatpak() const { return m_flatpak; }
    bool localsend() const { return m_localsend; }
    QVariantList adapters() const { return m_adapters; }
    QString onlineVia() const { return m_onlineVia; }
    bool running() const { return m_running; }
    bool receiving() const { return m_receiving; }
    QString folder() const { return m_folder; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void installLocalSend();
    Q_INVOKABLE void openLocalSend();
    Q_INVOKABLE void startAirDrop(const QString &adapter);
    Q_INVOKABLE void stopAirDrop();
    Q_INVOKABLE void openFolder();

public Q_SLOTS:
    void load() override;

Q_SIGNALS:
    void stateChanged();

private:
    void runAsync(const QString &busyText, const QStringList &args);

    bool m_busy = false, m_flatpak = false, m_localsend = false, m_running = false, m_receiving = false;
    QString m_busyText, m_error, m_onlineVia, m_folder;
    QVariantList m_adapters;
};
