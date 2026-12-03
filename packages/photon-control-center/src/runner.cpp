#include "runner.h"

#include <QFile>
#include <QProcess>
#include <QStandardPaths>

using namespace Qt::Literals::StringLiterals;

Runner::Runner(QObject *parent)
    : QObject(parent)
{
}

bool Runner::have(const QString &program) const
{
    return !QStandardPaths::findExecutable(program).isEmpty();
}

void Runner::run(const QString &key, const QStringList &argv)
{
    if (argv.isEmpty() || !have(argv.first())) {
        m_results.insert(key, QVariantMap{{u"ok"_s, false}, {u"code"_s, -1}, {u"out"_s, QString()}});
        Q_EMIT resultsChanged();
        return;
    }
    auto *p = new QProcess(this);
    p->setProgram(argv.first());
    p->setArguments(argv.mid(1));
    p->setProcessChannelMode(QProcess::SeparateChannels);
    connect(p, &QProcess::finished, this, [this, p, key](int code, QProcess::ExitStatus status) {
        const bool ok = status == QProcess::NormalExit && code == 0;
        m_results.insert(key, QVariantMap{{u"ok"_s, ok}, {u"code"_s, code}, {u"out"_s, QString::fromUtf8(p->readAllStandardOutput())}});
        p->deleteLater();
        Q_EMIT resultsChanged();
    });
    connect(p, &QProcess::errorOccurred, this, [this, p, key](QProcess::ProcessError err) {
        if (err != QProcess::FailedToStart) {
            return;
        }
        m_results.insert(key, QVariantMap{{u"ok"_s, false}, {u"code"_s, -1}, {u"out"_s, QString()}});
        p->deleteLater();
        Q_EMIT resultsChanged();
    });
    p->start();
}

bool Runner::start(const QStringList &argv)
{
    if (argv.isEmpty()) {
        return false;
    }
    return QProcess::startDetached(argv.first(), argv.mid(1));
}

QString Runner::readFile(const QString &path) const
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) {
        return {};
    }
    return QString::fromUtf8(f.read(1 << 20));
}

QString Runner::env(const QString &name) const
{
    return qEnvironmentVariable(name.toUtf8().constData());
}
