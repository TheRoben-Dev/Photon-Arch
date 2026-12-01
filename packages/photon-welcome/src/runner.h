// Runs Photon's command-line tools for Welcome's pages without blocking the
// window. Results land in `results` by key. Same as Control Center's.
#pragma once

#include <QObject>
#include <QStringList>
#include <QVariantMap>

class Runner : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap results READ results NOTIFY resultsChanged)
    Q_PROPERTY(QString home READ home CONSTANT)
    Q_PROPERTY(QStringList busy READ busy NOTIFY resultsChanged)

public:
    explicit Runner(QObject *parent = nullptr);
    QVariantMap results() const { return m_results; }
    QString home() const;
    QStringList busy() const { return m_busy; }

    // Run argv; when it ends, results[key] = {ok, code, out}. A command that
    // is not installed gives ok=false and code=-1.
    Q_INVOKABLE void run(const QString &key, const QStringList &argv);
    // Start argv detached (actions such as opening a terminal).
    Q_INVOKABLE bool start(const QStringList &argv);
    Q_INVOKABLE bool have(const QString &program) const;
    Q_INVOKABLE QString readFile(const QString &path) const;
    Q_INVOKABLE void copyText(const QString &text) const;
    // Welcome is done: do not start it at login again.
    Q_INVOKABLE void markDone() const;
    static QString donePath();

Q_SIGNALS:
    void resultsChanged();

private:
    QVariantMap m_results;
    QStringList m_busy;
    void done(const QString &key, const QVariantMap &result);
};
