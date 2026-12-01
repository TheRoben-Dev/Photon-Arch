// iCloud page (D-25). Front end over "photon-apple icloud": calendars and
// contacts through KDE's DAV resource, Drive and Photos through rclone.
// Everything here acts at once; there is nothing to Apply.
#pragma once

#include <KQuickConfigModule>
#include <QVariantList>

#include <functional>

class QProcess;

class IcloudKcm : public KQuickConfigModule
{
    Q_OBJECT
    Q_PROPERTY(bool busy READ busy NOTIFY stateChanged)
    Q_PROPERTY(QString busyText READ busyText NOTIFY stateChanged)
    Q_PROPERTY(QString error READ error NOTIFY stateChanged)
    Q_PROPERTY(bool pimInstalled READ pimInstalled NOTIFY stateChanged)
    Q_PROPERTY(QVariantList calendars READ calendars NOTIFY stateChanged)
    Q_PROPERTY(bool rcloneInstalled READ rcloneInstalled NOTIFY stateChanged)
    Q_PROPERTY(QString appleId READ appleId NOTIFY stateChanged)
    Q_PROPERTY(bool connected READ connected NOTIFY stateChanged)
    Q_PROPERTY(bool pendingCode READ pendingCode NOTIFY stateChanged)
    Q_PROPERTY(bool expired READ expired NOTIFY stateChanged)
    Q_PROPERTY(int daysLeft READ daysLeft NOTIFY stateChanged)
    Q_PROPERTY(bool drive READ drive NOTIFY stateChanged)
    Q_PROPERTY(bool photos READ photos NOTIFY stateChanged)
    Q_PROPERTY(QString folder READ folder NOTIFY stateChanged)

public:
    IcloudKcm(QObject *parent, const KPluginMetaData &data);

    bool busy() const { return m_busy; }
    QString busyText() const { return m_busyText; }
    QString error() const { return m_error; }
    bool pimInstalled() const { return m_pimInstalled; }
    QVariantList calendars() const { return m_calendars; }
    bool rcloneInstalled() const { return m_rcloneInstalled; }
    QString appleId() const { return m_appleId; }
    bool connected() const { return m_connected; }
    bool pendingCode() const { return m_pendingCode; }
    bool expired() const { return m_expired; }
    int daysLeft() const { return m_daysLeft; }
    bool drive() const { return m_drive; }
    bool photos() const { return m_photos; }
    QString folder() const { return m_folder; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void addCalendars();
    Q_INVOKABLE void openCalendarApp();
    Q_INVOKABLE void connectAccount(const QString &appleId, const QString &password);
    Q_INVOKABLE void sendCode(const QString &code);
    Q_INVOKABLE void setDrive(bool on);
    Q_INVOKABLE void setPhotos(bool on);
    Q_INVOKABLE void disconnectAccount();
    Q_INVOKABLE void openFolder();

public Q_SLOTS:
    void load() override;

Q_SIGNALS:
    void stateChanged();

private:
    // Runs photon-apple in the background; done(ok, stdout) on the UI thread.
    void runAsync(const QString &busyText, const QStringList &args, const QByteArray &input,
                  const std::function<void(bool, const QByteArray &)> &done = {});
    void readStatus(const QByteArray &json);
    void handleSignIn(bool ok, const QByteArray &out);

    QProcess *m_proc = nullptr;
    bool m_busy = false;
    QString m_busyText, m_error;
    bool m_pimInstalled = false, m_rcloneInstalled = false, m_connected = false, m_pendingCode = false;
    bool m_expired = false, m_drive = false, m_photos = false;
    int m_daysLeft = -1;
    QVariantList m_calendars;
    QString m_appleId, m_folder;
};
