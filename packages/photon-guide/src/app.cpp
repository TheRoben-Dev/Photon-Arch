#include "app.h"

#include <QClipboard>
#include <QDesktopServices>
#include <QFile>
#include <QGuiApplication>
#include <QProcess>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QUrl>

using namespace Qt::Literals::StringLiterals;

void App::openUrl(const QString &url)
{
    const QUrl u(url);
    if (u.scheme() == u"https"_s || u.scheme() == u"http"_s) {
        QDesktopServices::openUrl(u);
    }
}

void App::openPage(const QString &id)
{
    static const QRegularExpression valid(u"^[a-z0-9_-]+$"_s);
    if (!valid.match(id).hasMatch() || QStandardPaths::findExecutable(u"photon-control-center"_s).isEmpty()) {
        return;
    }
    QProcess::startDetached(u"photon-control-center"_s, {id});
}

void App::copy(const QString &text)
{
    QGuiApplication::clipboard()->setText(text);
}

QString App::readFile(const QString &path) const
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) {
        return {};
    }
    return QString::fromUtf8(f.read(256 * 1024));
}
