// AirPlay page for System Settings. A thin front end over the photon-airplay
// command line, which owns the settings files and the services.
#pragma once

#include <KQuickConfigModule>
#include <QJsonObject>
#include <QStringList>

class AirplayKcm : public KQuickConfigModule
{
    Q_OBJECT
    Q_PROPERTY(QString name READ name WRITE setName NOTIFY changed)
    Q_PROPERTY(QString hostname READ hostname NOTIFY changed)
    Q_PROPERTY(bool audio READ audio WRITE setAudio NOTIFY changed)
    Q_PROPERTY(bool screen READ screen WRITE setScreen NOTIFY changed)
    Q_PROPERTY(bool fullscreen READ fullscreen WRITE setFullscreen NOTIFY changed)
    Q_PROPERTY(bool send READ send WRITE setSend NOTIFY changed)
    Q_PROPERTY(QString pin READ pin WRITE setPin NOTIFY changed)
    Q_PROPERTY(bool pinValid READ pinValid NOTIFY changed)
    Q_PROPERTY(bool nameValid READ nameValid NOTIFY changed)
    Q_PROPERTY(QString screenPorts READ screenPorts NOTIFY changed)
    Q_PROPERTY(bool firewall READ firewall NOTIFY changed)
    Q_PROPERTY(QString audioState READ audioState NOTIFY stateChanged)
    Q_PROPERTY(QString screenState READ screenState NOTIFY stateChanged)
    Q_PROPERTY(QString nqptpState READ nqptpState NOTIFY stateChanged)
    Q_PROPERTY(QString avahiState READ avahiState NOTIFY stateChanged)
    Q_PROPERTY(QStringList speakers READ speakers NOTIFY stateChanged)
    Q_PROPERTY(QString error READ error NOTIFY stateChanged)

public:
    AirplayKcm(QObject *parent, const KPluginMetaData &data);

    QString name() const { return m_name; }
    QString hostname() const { return m_hostname; }
    bool audio() const { return m_audio; }
    bool screen() const { return m_screen; }
    bool fullscreen() const { return m_fullscreen; }
    bool send() const { return m_send; }
    QString pin() const { return m_pin; }
    bool pinValid() const;
    bool nameValid() const;
    QString screenPorts() const { return m_screenPorts; }
    bool firewall() const { return m_firewall; }
    QString audioState() const { return m_audioState; }
    QString screenState() const { return m_screenState; }
    QString nqptpState() const { return m_nqptpState; }
    QString avahiState() const { return m_avahiState; }
    QStringList speakers() const { return m_speakers; }
    QString error() const { return m_error; }

    void setName(const QString &v);
    void setAudio(bool v);
    void setScreen(bool v);
    void setFullscreen(bool v);
    void setSend(bool v);
    void setPin(const QString &v);

    Q_INVOKABLE void refresh();

public Q_SLOTS:
    void load() override;
    void save() override;
    void defaults() override;

Q_SIGNALS:
    void changed();
    void stateChanged();

private:
    bool run(const QStringList &args, QByteArray *out = nullptr);
    void readStatus(bool settingsToo);
    void readSpeakers();
    void updateNeedsSave();

    QJsonObject m_saved;
    QString m_name, m_hostname, m_pin, m_screenPorts;
    bool m_audio = true, m_screen = true, m_fullscreen = false, m_send = true, m_firewall = false;
    QString m_audioState, m_screenState, m_nqptpState, m_avahiState, m_error;
    QStringList m_speakers;
};
