// Flathub's apps, through libflatpak. Everything here takes its time: only call it outside the window's thread
#pragma once
#include "app.h"
#include <functional>

typedef struct _GCancellable GCancellable;

namespace Flathub
{
struct Details {
    quint64 download = 0, size = 0;
    QStringList access;
    bool dead = false; // no longer kept up
};
QHash<QString, Details> offered(); // by ref, from the last visit when there is no internet
QHash<QString, QString> installed(); // apps by ref, and their version
QStringList updates();             // refs of apps and what they share
QStringList access(const QByteArray &metadata);

enum Kind { Install, Remove, Update };
// Returns what went wrong, "" when all is well, or "cancelled"
QString run(Kind kind, const QStringList &refs, GCancellable *cancel, const std::function<void(double)> &progress);
void refreshList(); // the texts and pictures of all apps
}
