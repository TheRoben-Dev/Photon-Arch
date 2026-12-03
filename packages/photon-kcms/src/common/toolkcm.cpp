#include "toolkcm.h"

#include <QClipboard>
#include <QFile>
#include <QGuiApplication>
#include <QProcess>
#include <QStandardPaths>

using namespace Qt::Literals::StringLiterals;

ToolKcm::ToolKcm(QObject *parent, const KPluginMetaData &data)
    : KQuickConfigModule(parent, data)
{
    setButtons(NoAdditionalButton);
}

bool ToolKcm::have(const QString &program) const
{
    return !QStandardPaths::findExecutable(program).isEmpty();
}

void ToolKcm::run(const QString &key, const QStringList &argv)
{
    runInput(key, argv, QString());
}

void ToolKcm::runInput(const QString &key, const QStringList &argv, const QString &input)
{
    auto fail = [this, key](const QString &why) {
        m_results.insert(key, QVariantMap{{u"ok"_s, false}, {u"code"_s, -1}, {u"out"_s, QString()}, {u"err"_s, why}});
        m_busy.removeAll(key);
        Q_EMIT resultsChanged();
        Q_EMIT finished(key, false);
    };
    if (argv.isEmpty() || !have(argv.first())) {
        fail(argv.isEmpty() ? QString() : argv.first() + u" is not installed"_s);
        return;
    }
    if (!m_busy.contains(key)) {
        m_busy << key;
        Q_EMIT resultsChanged();
    }
    auto *p = new QProcess(this);
    p->setProgram(argv.first());
    p->setArguments(argv.mid(1));
    connect(p, &QProcess::finished, this, [this, p, key](int code, QProcess::ExitStatus status) {
        const bool ok = status == QProcess::NormalExit && code == 0;
        m_results.insert(key,
                         QVariantMap{{u"ok"_s, ok},
                                     {u"code"_s, code},
                                     {u"out"_s, QString::fromUtf8(p->readAllStandardOutput())},
                                     {u"err"_s, QString::fromUtf8(p->readAllStandardError()).trimmed()}});
        m_busy.removeAll(key);
        p->deleteLater();
        Q_EMIT resultsChanged();
        Q_EMIT finished(key, ok);
    });
    connect(p, &QProcess::errorOccurred, this, [p, fail](QProcess::ProcessError err) {
        if (err == QProcess::FailedToStart) {
            p->deleteLater();
            fail(p->errorString());
        }
    });
    p->start();
    if (!input.isEmpty()) {
        p->write(input.toUtf8());
        p->write("\n");
    }
    p->closeWriteChannel();
}

bool ToolKcm::start(const QStringList &argv)
{
    return !argv.isEmpty() && QProcess::startDetached(argv.first(), argv.mid(1));
}

QString ToolKcm::readFile(const QString &path) const
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) {
        return {};
    }
    return QString::fromUtf8(f.read(1 << 20));
}

void ToolKcm::copyText(const QString &text) const
{
    if (auto *cb = QGuiApplication::clipboard()) {
        cb->setText(text);
    }
}
