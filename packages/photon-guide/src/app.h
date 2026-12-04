// What the guide's QML needs from outside: links, Control Center pages, the
// clipboard and small text files.
#pragma once

#include <QObject>
#include <QString>

class App : public QObject
{
    Q_OBJECT
public:
    using QObject::QObject;
    // https:// in the browser; anything else is refused.
    Q_INVOKABLE void openUrl(const QString &url);
    // A Control Center page or section by id (photon-control-center ID).
    Q_INVOKABLE void openPage(const QString &id);
    Q_INVOKABLE void copy(const QString &text);
    Q_INVOKABLE QString readFile(const QString &path) const;
};
