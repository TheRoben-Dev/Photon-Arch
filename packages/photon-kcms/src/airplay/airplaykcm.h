// AirPlay page for System Settings. A thin front end over the photon-airplay
// command line, which owns the settings files and the services.
#pragma once

#include <KQuickConfigModule>
#include <QJsonObject>
#include <QStringList>
#include <QVariantList>

class AirplayKcm : public KQuickConfigModule
{
    Q_OBJECT
    // Settings (saved with Apply)
    Q_PROPERTY(QString name READ name WRITE setName NOTIFY changed)
    Q_PROPERTY(bool audio READ audio WRITE setAudio NOTIFY changed)
    Q_PROPERTY(QString audioOutput READ audioOutput WRITE setAudioOutput NOTIFY changed)
    Q_PROPERTY(bool fixedVolume READ fixedVolume WRITE setFixedVolume NOTIFY changed)
    Q_PROPERTY(bool classicAudio READ classicAudio WRITE setClassicAudio NOTIFY changed)
    Q_PROPERTY(int offsetMs READ offsetMs WRITE setOffsetMs NOTIFY changed)
    Q_PROPERTY(bool screen READ screen WRITE setScreen NOTIFY changed)
    Q_PROPERTY(bool fullscreen READ fullscreen WRITE setFullscreen NOTIFY changed)
    Q_PROPERTY(QString screenResolution READ screenResolution WRITE setScreenResolution NOTIFY changed)
    Q_PROPERTY(int screenFps READ screenFps WRITE setScreenFps NOTIFY changed)
    Q_PROPERTY(bool screenTakeover READ screenTakeover WRITE setScreenTakeover NOTIFY changed)
    Q_PROPERTY(QString pin READ pin WRITE setPin NOTIFY changed)
    Q_PROPERTY(bool send READ send WRITE setSend NOTIFY changed)
    Q_PROPERTY(QStringList sendGroup READ sendGroup WRITE setSendGroup NOTIFY changed)
    Q_PROPERTY(QString sendFavourite READ sendFavourite WRITE setSendFavourite NOTIFY changed)
    Q_PROPERTY(bool pinValid READ pinValid NOTIFY changed)
    Q_PROPERTY(bool nameValid READ nameValid NOTIFY changed)

    // State (read live)
    Q_PROPERTY(QString hostname READ hostname NOTIFY stateChanged)
    Q_PROPERTY(QString screenPorts READ screenPorts NOTIFY stateChanged)
    Q_PROPERTY(bool firewall READ firewall NOTIFY stateChanged)
    Q_PROPERTY(int screenPairedDevices READ screenPairedDevices NOTIFY stateChanged)
    Q_PROPERTY(QString effectivePin READ effectivePin NOTIFY stateChanged)
    Q_PROPERTY(QVariantList networks READ networks NOTIFY stateChanged)
    Q_PROPERTY(QString audioState READ audioState NOTIFY stateChanged)
    Q_PROPERTY(QString screenState READ screenState NOTIFY stateChanged)
    Q_PROPERTY(QString nqptpState READ nqptpState NOTIFY stateChanged)
    Q_PROPERTY(QString avahiState READ avahiState NOTIFY stateChanged)
    Q_PROPERTY(QVariantList speakers READ speakers NOTIFY stateChanged)
    Q_PROPERTY(QVariantList outputs READ outputs NOTIFY stateChanged)
    Q_PROPERTY(bool playing READ playing NOTIFY stateChanged)
    Q_PROPERTY(QString playingFrom READ playingFrom NOTIFY stateChanged)
    Q_PROPERTY(QString playingTitle READ playingTitle NOTIFY stateChanged)
    Q_PROPERTY(QString playingArtist READ playingArtist NOTIFY stateChanged)
    Q_PROPERTY(QString error READ error NOTIFY stateChanged)

public:
    AirplayKcm(QObject *parent, const KPluginMetaData &data);

    QString name() const { return m_name; }
    bool audio() const { return m_audio; }
    QString audioOutput() const { return m_audioOutput; }
    bool fixedVolume() const { return m_fixedVolume; }
    bool classicAudio() const { return m_classicAudio; }
    int offsetMs() const { return m_offsetMs; }
    bool screen() const { return m_screen; }
    bool fullscreen() const { return m_fullscreen; }
    QString screenResolution() const { return m_screenResolution; }
    int screenFps() const { return m_screenFps; }
    bool screenTakeover() const { return m_screenTakeover; }
    QString pin() const { return m_pin; }
    bool send() const { return m_send; }
    QStringList sendGroup() const { return m_sendGroup; }
    QString sendFavourite() const { return m_sendFavourite; }
    bool pinValid() const;
    bool nameValid() const;

    QString hostname() const { return m_hostname; }
    QString screenPorts() const { return m_screenPorts; }
    bool firewall() const { return m_firewall; }
    int screenPairedDevices() const { return m_screenPairedDevices; }
    QString effectivePin() const { return m_effectivePin; }
    QVariantList networks() const { return m_networks; }
    QString audioState() const { return m_audioState; }
    QString screenState() const { return m_screenState; }
    QString nqptpState() const { return m_nqptpState; }
    QString avahiState() const { return m_avahiState; }
    QVariantList speakers() const { return m_speakers; }
    QVariantList outputs() const { return m_outputs; }
    bool playing() const { return m_playing; }
    QString playingFrom() const { return m_playingFrom; }
    QString playingTitle() const { return m_playingTitle; }
    QString playingArtist() const { return m_playingArtist; }
    QString error() const { return m_error; }

    void setName(const QString &v);
    void setAudio(bool v);
    void setAudioOutput(const QString &v);
    void setFixedVolume(bool v);
    void setClassicAudio(bool v);
    void setOffsetMs(int v);
    void setScreen(bool v);
    void setFullscreen(bool v);
    void setScreenResolution(const QString &v);
    void setScreenFps(int v);
    void setScreenTakeover(bool v);
    void setPin(const QString &v);
    void setSend(bool v);
    void setSendGroup(const QStringList &v);
    void setSendFavourite(const QString &v);

    Q_INVOKABLE void refresh();
    // Act at once, outside Apply: these change what is playing, not settings.
    Q_INVOKABLE void setSpeakerVolume(const QString &sink, int percent);
    Q_INVOKABLE void playOn(const QString &sink);
    Q_INVOKABLE void playLocal();
    Q_INVOKABLE void disconnectAudio();
    Q_INVOKABLE void forgetScreenDevices();
    Q_INVOKABLE void setInGroup(const QString &description, bool in);
    // Mark the network(s) this computer is on as home, or not (D-08).
    Q_INVOKABLE void setHomeNetwork(bool home);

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
    void readNowPlaying();
    void updateNeedsSave();
    bool isDefault() const;

    QJsonObject m_saved;
    QString m_name, m_pin, m_audioOutput, m_screenResolution = QStringLiteral("auto"), m_sendFavourite;
    bool m_audio = true, m_screen = true, m_fullscreen = false, m_send = true;
    bool m_fixedVolume = false, m_screenTakeover = false, m_classicAudio = false;
    int m_offsetMs = 0, m_screenFps = 60;
    QStringList m_sendGroup;

    QString m_hostname, m_screenPorts, m_effectivePin;
    bool m_firewall = false;
    int m_screenPairedDevices = 0;
    QString m_audioState, m_screenState, m_nqptpState, m_avahiState, m_error;
    QVariantList m_speakers, m_outputs, m_networks;
    bool m_playing = false;
    QString m_playingFrom, m_playingTitle, m_playingArtist;
};
