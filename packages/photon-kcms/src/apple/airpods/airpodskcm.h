// AirPods page (D-25). Front end over "photon-apple airpods": LibrePods does
// the talking to the AirPods; this page switches it on and shows the state.
#pragma once

#include <KQuickConfigModule>
#include <QVariantList>

class AirpodsKcm : public KQuickConfigModule
{
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY stateChanged)
    Q_PROPERTY(QString error READ error NOTIFY stateChanged)
    Q_PROPERTY(QString notice READ notice NOTIFY stateChanged)
    Q_PROPERTY(bool featuresOn READ featuresOn NOTIFY stateChanged)
    Q_PROPERTY(bool installed READ installed NOTIFY stateChanged)
    Q_PROPERTY(bool running READ running NOTIFY stateChanged)
    Q_PROPERTY(QVariantList airpods READ airpods NOTIFY stateChanged)

public:
    AirpodsKcm(QObject *parent, const KPluginMetaData &data);

    bool busy() const { return m_busy; }
    QString error() const { return m_error; }
    QString notice() const { return m_notice; }
    bool featuresOn() const { return m_featuresOn; }
    bool installed() const { return m_installed; }
    bool running() const { return m_running; }
    QVariantList airpods() const { return m_airpods; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setFeatures(bool on);
    Q_INVOKABLE void openLibrePods();
    Q_INVOKABLE void openBluetooth();

public Q_SLOTS:
    void load() override;

Q_SIGNALS:
    void stateChanged();

private:
    bool m_busy = false, m_featuresOn = false, m_installed = false, m_running = false;
    QString m_error, m_notice;
    QVariantList m_airpods;
};
