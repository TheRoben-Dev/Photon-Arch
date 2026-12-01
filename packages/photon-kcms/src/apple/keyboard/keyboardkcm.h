// Magic Keyboard & Trackpad page (D-25). A thin front end over the
// photon-apple command line, which owns the settings and asks polkit for the
// system-wide ones.
#pragma once

#include <KQuickConfigModule>
#include <QJsonObject>
#include <QVariantList>

class KeyboardKcm : public KQuickConfigModule
{
    Q_OBJECT
    // Settings (saved with Apply)
    Q_PROPERTY(int fnmode READ fnmode WRITE setFnmode NOTIFY changed)
    Q_PROPERTY(bool swapOptCmd READ swapOptCmd WRITE setSwapOptCmd NOTIFY changed)
    Q_PROPERTY(int isoLayout READ isoLayout WRITE setIsoLayout NOTIFY changed)
    Q_PROPERTY(bool macShortcuts READ macShortcuts WRITE setMacShortcuts NOTIFY changed)
    Q_PROPERTY(bool appleSymbols READ appleSymbols WRITE setAppleSymbols NOTIFY changed)

    // State (read live)
    Q_PROPERTY(QVariantList devices READ devices NOTIFY stateChanged)
    Q_PROPERTY(bool driverLoaded READ driverLoaded NOTIFY stateChanged)
    Q_PROPERTY(bool keydActive READ keydActive NOTIFY stateChanged)
    Q_PROPERTY(bool hasKeyboard READ hasKeyboard NOTIFY stateChanged)
    Q_PROPERTY(bool hasTrackpad READ hasTrackpad NOTIFY stateChanged)
    Q_PROPERTY(QString error READ error NOTIFY stateChanged)
    Q_PROPERTY(QString notice READ notice NOTIFY stateChanged)

public:
    KeyboardKcm(QObject *parent, const KPluginMetaData &data);

    int fnmode() const { return m_fnmode; }
    bool swapOptCmd() const { return m_swapOptCmd; }
    int isoLayout() const { return m_isoLayout; }
    bool macShortcuts() const { return m_macShortcuts; }
    bool appleSymbols() const { return m_appleSymbols; }
    QVariantList devices() const { return m_devices; }
    bool driverLoaded() const { return m_driverLoaded; }
    bool keydActive() const { return m_keydActive; }
    bool hasKeyboard() const;
    bool hasTrackpad() const;
    QString error() const { return m_error; }
    QString notice() const { return m_notice; }

    void setFnmode(int v);
    void setSwapOptCmd(bool v);
    void setIsoLayout(int v);
    void setMacShortcuts(bool v);
    void setAppleSymbols(bool v);

    Q_INVOKABLE void refresh();
    // Acts at once: tap to click, natural scrolling, two-finger right click.
    Q_INVOKABLE void applyTrackpadDefaults();

public Q_SLOTS:
    void load() override;
    void save() override;
    void defaults() override;

Q_SIGNALS:
    void changed();
    void stateChanged();

private:
    bool run(const QStringList &args, QByteArray *out = nullptr, int timeoutMs = 15000);
    void readStatus(bool settingsToo);
    void updateNeedsSave();
    bool isDefault() const;

    // Saved values, to tell what changed
    int m_savedFnmode = 3, m_savedIsoLayout = -1;
    bool m_savedSwap = false, m_savedMac = false, m_savedSymbols = false;

    int m_fnmode = 3, m_isoLayout = -1;
    bool m_swapOptCmd = false, m_macShortcuts = false, m_appleSymbols = false;

    QVariantList m_devices;
    bool m_driverLoaded = false, m_keydActive = false;
    QString m_error, m_notice;
};
