// A Photon settings page whose logic is a Photon command-line tool. The page
// (QML) asks for commands through `kcm`; results come back in `kcm.results`
// by key, so a slow tool never freezes the page. Changes act at once, like
// switches in Plasma's quick settings: no Apply button.
#pragma once

#include <KQuickConfigModule>
#include <QStringList>
#include <QVariantMap>

class ToolKcm : public KQuickConfigModule
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap results READ results NOTIFY resultsChanged)
    Q_PROPERTY(QStringList busy READ busy NOTIFY resultsChanged)

public:
    ToolKcm(QObject *parent, const KPluginMetaData &data);

    QVariantMap results() const { return m_results; }
    QStringList busy() const { return m_busy; }

    // Run argv; when it ends, results[key] = {ok, code, out, err}.
    Q_INVOKABLE void run(const QString &key, const QStringList &argv);
    // The same, with input written to its stdin (a password: never in argv,
    // where other users could read it in /proc).
    Q_INVOKABLE void runInput(const QString &key, const QStringList &argv, const QString &input);
    // Start argv on its own (a terminal, an app); true if it started.
    Q_INVOKABLE bool start(const QStringList &argv);
    Q_INVOKABLE bool have(const QString &program) const;
    Q_INVOKABLE QString readFile(const QString &path) const;
    Q_INVOKABLE void copyText(const QString &text) const;

Q_SIGNALS:
    void resultsChanged();
    // Emitted with the key when a command ends.
    void finished(const QString &key, bool ok);

private:
    QVariantMap m_results;
    QStringList m_busy;
};
