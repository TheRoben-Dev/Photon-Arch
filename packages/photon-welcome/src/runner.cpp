#include "runner.h"

#include <QClipboard>
#include <QDir>
#include <QFile>
#include <QGuiApplication>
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
        done(key, QVariantMap{{u"ok"_s, false}, {u"code"_s, -1}, {u"out"_s, QString()}, {u"err"_s, QString()}});
        return;
    }
    m_busy.append(key);
    Q_EMIT resultsChanged();
    auto *p = new QProcess(this);
    p->setProgram(argv.first());
    p->setArguments(argv.mid(1));
    p->setProcessChannelMode(QProcess::SeparateChannels);
    connect(p, &QProcess::finished, this, [this, p, key](int code, QProcess::ExitStatus status) {
        const bool ok = status == QProcess::NormalExit && code == 0;
        done(key,
             QVariantMap{{u"ok"_s, ok},
                         {u"code"_s, code},
                         {u"out"_s, QString::fromUtf8(p->readAllStandardOutput())},
                         {u"err"_s, QString::fromUtf8(p->readAllStandardError()).trimmed()}});
        p->deleteLater();
    });
    connect(p, &QProcess::errorOccurred, this, [this, p, key](QProcess::ProcessError err) {
        if (err != QProcess::FailedToStart) {
            return;
        }
        done(key, QVariantMap{{u"ok"_s, false}, {u"code"_s, -1}, {u"out"_s, QString()}, {u"err"_s, QString()}});
        p->deleteLater();
    });
    p->start();
}

void Runner::done(const QString &key, const QVariantMap &result)
{
    m_busy.removeOne(key);
    m_results.insert(key, result);
    Q_EMIT resultsChanged();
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

QString Runner::home() const
{
    return QDir::homePath();
}

void Runner::copyText(const QString &text) const
{
    QGuiApplication::clipboard()->setText(text);
}

QString Runner::donePath()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + u"/photon/welcome-done"_s;
}

void Runner::markDone() const
{
    const QString path = donePath();
    QDir().mkpath(path.left(path.lastIndexOf(u'/')));
    QFile f(path);
    if (f.open(QIODevice::WriteOnly)) {
        f.write("Photon Welcome finished. Delete this file to see it again at the next login.\n");
    }
}
