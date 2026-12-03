// iPad as a Display page (D-25). Front end over "photon-apple ipad": KDE's
// krfb-virtualmonitor makes an extra screen and serves it over VNC.
#pragma once

#include <KQuickConfigModule>
#include <QVariantList>

class IpadKcm : public KQuickConfigModule
{
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY stateChanged)
    Q_PROPERTY(QString error READ error NOTIFY stateChanged)
    Q_PROPERTY(bool running READ running NOTIFY stateChanged)
    Q_PROPERTY(QString model READ model WRITE setModel NOTIFY stateChanged)
    Q_PROPERTY(QVariantList models READ models CONSTANT)
    Q_PROPERTY(QString password READ password NOTIFY stateChanged)
    Q_PROPERTY(int port READ port NOTIFY stateChanged)
    Q_PROPERTY(QStringList addresses READ addresses NOTIFY stateChanged)
    Q_PROPERTY(QString hostname READ hostname NOTIFY stateChanged)

public:
    IpadKcm(QObject *parent, const KPluginMetaData &data);

    bool busy() const { return m_busy; }
    QString error() const { return m_error; }
    bool running() const { return m_running; }
    QString model() const { return m_model; }
    QVariantList models() const { return m_models; }
    QString password() const { return m_password; }
    int port() const { return m_port; }
    QStringList addresses() const { return m_addresses; }
    QString hostname() const { return m_hostname; }
    void setModel(const QString &m);

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void start();
    Q_INVOKABLE void stop();
    Q_INVOKABLE void openDisplaySettings();

public Q_SLOTS:
    void load() override;

Q_SIGNALS:
    void stateChanged();

private:
    void runAsync(const QStringList &args);

    bool m_busy = false, m_running = false;
    QString m_error, m_model = QStringLiteral("air11"), m_password, m_hostname;
    QVariantList m_models;
    int m_port = 5901;
    QStringList m_addresses;
};
