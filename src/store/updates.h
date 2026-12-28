#pragma once
#include <QSet>
#include <QString>

// Which packages get a security fix by updating, from what "apt-cache policy" says. PackageKit doesn't tell for Ubuntu.
// The newest version comes first and *** marks the installed one, so all that stands above it is new.
inline QSet<QString> securityFixes(const QByteArray &policy)
{
    QSet<QString> found;
    QString name;
    bool newer = false;
    for (const QByteArray &line : policy.split('\n')) {
        if (!line.isEmpty() && !line.startsWith(' ')) {
            name = QString::fromUtf8(line.chopped(1)).section(u':', 0, 0);
            newer = true;
        } else if (line.startsWith(" ***")) {
            newer = false;
        } else if (newer && line.contains("-security/")) {
            found << name;
        }
    }
    return found;
}
