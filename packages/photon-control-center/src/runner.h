// Runs Photon's command-line tools for the QML parts of the shell (the
// overview), without blocking the window. Results land in `results` by key.
#pragma once

#include <QObject>
#include <QStringList>
#include <QVariantMap>

class Runner : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap results READ results NOTIFY resultsChanged)

public:
    explicit Runner(QObject *parent = nullptr);
    QVariantMap results() const { return m_results; }

    // Run argv; when it ends, results[key] = {ok, code, out}. A command that
    // is not installed gives ok=false and code=-1.
    Q_INVOKABLE void run(const QString &key, const QStringList &argv);
    // Start argv detached (actions such as opening a terminal).
    Q_INVOKABLE bool start(const QStringList &argv);
    Q_INVOKABLE bool have(const QString &program) const;
    Q_INVOKABLE QString readFile(const QString &path) const;
    // An environment variable of the session (USER, XDG_SESSION_TYPE...).
    Q_INVOKABLE QString env(const QString &name) const;

Q_SIGNALS:
    void resultsChanged();

private:
    QVariantMap m_results;
};
