#include "flathub.h"
#include <KLocalizedString>
#include <QDebug>
#include <flatpak.h>

using namespace Qt::StringLiterals;

namespace
{
constexpr auto REMOTE = "flathub";

template<typename T>
struct Drop {
    void operator()(T *object) const { g_object_unref(object); }
};
template<typename T>
using Ref = std::unique_ptr<T, Drop<T>>;
using List = std::unique_ptr<GPtrArray, decltype(&g_ptr_array_unref)>;

Ref<FlatpakInstallation> system()
{
    g_autoptr(GError) error = nullptr;
    Ref<FlatpakInstallation> all(flatpak_installation_new_system(nullptr, &error));
    if (!all)
        qWarning() << "App Store: Flatpak is not usable:" << error->message;
    return all;
}

QString name(gpointer ref)
{
    g_autofree char *text = flatpak_ref_format_ref(FLATPAK_REF(ref));
    return QString::fromUtf8(text);
}

QString plain(const GError *error)
{
    if (g_error_matches(error, G_IO_ERROR, G_IO_ERROR_CANCELLED) || g_error_matches(error, FLATPAK_ERROR, FLATPAK_ERROR_ABORTED))
        return u"cancelled"_s;
    if (g_error_matches(error, FLATPAK_ERROR, FLATPAK_ERROR_OUT_OF_SPACE) || g_error_matches(error, G_IO_ERROR, G_IO_ERROR_NO_SPACE))
        return i18nd("orelune", "There is not enough free space on the disk.");
    if (error->domain == G_RESOLVER_ERROR || g_error_matches(error, G_IO_ERROR, G_IO_ERROR_HOST_NOT_FOUND) || g_error_matches(error, G_IO_ERROR, G_IO_ERROR_NETWORK_UNREACHABLE)
        || g_error_matches(error, G_IO_ERROR, G_IO_ERROR_TIMED_OUT))
        return i18nd("orelune", "There is no connection to the store. Check your internet.");
    if (g_error_matches(error, FLATPAK_ERROR, FLATPAK_ERROR_NOT_AUTHORIZED) || g_error_matches(error, G_IO_ERROR, G_IO_ERROR_PERMISSION_DENIED))
        return u"cancelled"_s; // the password question was closed
    return QString::fromUtf8(error->message);
}

// How far a whole run is, by the bytes that each part of it has to fetch
struct Run {
    const std::function<void(double)> &progress;
    double all = 0, done = 0, current = 0;
};
double weight(FlatpakTransactionOperation *operation)
{
    return double(flatpak_transaction_operation_get_download_size(operation)) + 1e6;
}
}

QStringList Flathub::access(const QByteArray &metadata)
{
    g_autoptr(GKeyFile) file = g_key_file_new();
    if (!g_key_file_load_from_data(file, metadata.constData(), metadata.size(), G_KEY_FILE_NONE, nullptr))
        return {u"system"_s}; // unknown is not harmless
    const auto list = [&file](const char *group, const char *key) {
        g_auto(GStrv) values = g_key_file_get_string_list(file, group, key, nullptr, nullptr);
        QStringList found;
        for (char **value = values; value && *value; ++value)
            found << QString::fromUtf8(*value);
        return found;
    };
    QStringList found;
    g_autofree char *spawn = g_key_file_get_string(file, "Session Bus Policy", "org.freedesktop.Flatpak", nullptr);
    if (spawn && qstrcmp(spawn, "none") != 0)
        found << u"system"_s; // may start programs outside its sandbox
    if (list("Context", "shared").contains(u"network"_s))
        found << u"internet"_s;
    const QStringList places = list("Context", "filesystems");
    for (QString place : places) {
        if (place.startsWith(u'!'))
            continue;
        place = place.section(u':', 0, 0);
        if (place == "host"_L1 || place == "home"_L1 || place == "~"_L1 || place == "/home"_L1)
            found << u"files"_s;
        else if (place.startsWith("xdg-"_L1) && !place.startsWith("xdg-run"_L1) && !place.startsWith("xdg-config"_L1) && !place.startsWith("xdg-data"_L1) && !place.startsWith("xdg-cache"_L1))
            found << u"folder:"_s + place.section(u'/', 0, 0).mid(4);
    }
    if (list("Context", "devices").contains(u"all"_s))
        found << u"devices"_s;
    if (list("Context", "sockets").contains(u"pulseaudio"_s))
        found << u"sound"_s;
    found.removeDuplicates();
    return found;
}

QHash<QString, Flathub::Details> Flathub::offered()
{
    QHash<QString, Details> found;
    const auto all = system();
    if (!all)
        return found;
    g_autoptr(GError) error = nullptr;
    GPtrArray *refs = flatpak_installation_list_remote_refs_sync(all.get(), REMOTE, nullptr, &error);
    if (!refs)
        refs = flatpak_installation_list_remote_refs_sync_full(all.get(), REMOTE, FLATPAK_QUERY_FLAGS_ONLY_CACHED, nullptr, nullptr);
    if (!refs)
        return found;
    const List list(refs, g_ptr_array_unref);
    for (guint i = 0; i < list->len; ++i) {
        auto one = FLATPAK_REMOTE_REF(g_ptr_array_index(list.get(), i));
        if (flatpak_ref_get_kind(FLATPAK_REF(one)) != FLATPAK_REF_KIND_APP)
            continue;
        gsize size = 0;
        GBytes *metadata = flatpak_remote_ref_get_metadata(one);
        const auto data = metadata ? static_cast<const char *>(g_bytes_get_data(metadata, &size)) : nullptr;
        found.insert(name(one), {flatpak_remote_ref_get_download_size(one), flatpak_remote_ref_get_installed_size(one), access(QByteArray(data, size)),
                                 flatpak_remote_ref_get_eol(one) || flatpak_remote_ref_get_eol_rebase(one)});
    }
    return found;
}

QHash<QString, QString> Flathub::installed()
{
    QHash<QString, QString> found;
    if (const auto all = system()) {
        if (GPtrArray *refs = flatpak_installation_list_installed_refs_by_kind(all.get(), FLATPAK_REF_KIND_APP, nullptr, nullptr)) {
            const List list(refs, g_ptr_array_unref);
            for (guint i = 0; i < list->len; ++i) {
                auto one = FLATPAK_INSTALLED_REF(g_ptr_array_index(list.get(), i));
                const QString version = QString::fromUtf8(flatpak_installed_ref_get_appdata_version(one));
                found.insert(name(one), version.isEmpty() ? u"?"_s : version);
            }
        }
    }
    return found;
}

QStringList Flathub::updates()
{
    QStringList found;
    if (const auto all = system()) {
        if (GPtrArray *refs = flatpak_installation_list_installed_refs_for_update(all.get(), nullptr, nullptr)) {
            const List list(refs, g_ptr_array_unref);
            for (guint i = 0; i < list->len; ++i)
                found << name(g_ptr_array_index(list.get(), i));
        }
    }
    return found;
}

void Flathub::refreshList()
{
    g_autoptr(GError) error = nullptr;
    if (const auto all = system(); all && !flatpak_installation_update_appstream_sync(all.get(), REMOTE, nullptr, nullptr, nullptr, &error))
        qWarning() << "App Store: could not refresh Flathub's list:" << error->message;
}

QString Flathub::run(Kind kind, const QStringList &refs, GCancellable *cancel, const std::function<void(double)> &progress)
{
    const auto all = system();
    if (!all)
        return i18nd("orelune", "Flathub can't be reached on this system.");
    g_autoptr(GError) error = nullptr;
    const Ref<FlatpakTransaction> work(flatpak_transaction_new_for_installation(all.get(), cancel, &error));
    if (!work)
        return plain(error);

    for (const QString &ref : refs) {
        const QByteArray one = ref.toUtf8();
        const bool added = kind == Install ? flatpak_transaction_add_install(work.get(), REMOTE, one, nullptr, &error)
            : kind == Update               ? flatpak_transaction_add_update(work.get(), one, nullptr, nullptr, &error)
                                           : flatpak_transaction_add_uninstall(work.get(), one, &error);
        if (!added && !g_error_matches(error, FLATPAK_ERROR, FLATPAK_ERROR_ALREADY_INSTALLED))
            return plain(error);
        g_clear_error(&error);
    }

    Run run{progress};
    g_signal_connect(work.get(), "ready", G_CALLBACK(+[](FlatpakTransaction *work, Run *run) -> gboolean {
                         GList *operations = flatpak_transaction_get_operations(work);
                         for (GList *one = operations; one; one = one->next)
                             run->all += weight(FLATPAK_TRANSACTION_OPERATION(one->data));
                         g_list_free_full(operations, g_object_unref);
                         return true;
                     }), &run);
    g_signal_connect(work.get(), "new-operation", G_CALLBACK(+[](FlatpakTransaction *, FlatpakTransactionOperation *operation, FlatpakTransactionProgress *part, Run *run) {
                         run->current = weight(operation);
                         flatpak_transaction_progress_set_update_frequency(part, 150);
                         g_signal_connect(part, "changed", G_CALLBACK(+[](FlatpakTransactionProgress *part, Run *run) {
                                              if (run->all > 0)
                                                  run->progress((run->done + run->current * flatpak_transaction_progress_get_progress(part) / 100) / run->all);
                                          }), run);
                     }), &run);
    g_signal_connect(work.get(), "operation-done", G_CALLBACK(+[](FlatpakTransaction *, FlatpakTransactionOperation *, const char *, int, Run *run) { run->done += run->current; }), &run);
    // An app that was given a new name: move to it, with everything it knows
    g_signal_connect(work.get(), "end-of-lifed-with-rebase", G_CALLBACK(+[](FlatpakTransaction *work, const char *remote, const char *ref, const char *, const char *renamed, const char **before) -> gboolean {
                         return renamed && flatpak_transaction_add_rebase_and_uninstall(work, remote, renamed, ref, nullptr, before, nullptr);
                     }), nullptr);
    if (!flatpak_transaction_run(work.get(), cancel, &error) && !g_error_matches(error, FLATPAK_ERROR, FLATPAK_ERROR_ALREADY_INSTALLED))
        return plain(error);

    if (kind == Remove) { // and what only this app needed, often more than the app itself
        if (GPtrArray *rest = flatpak_installation_list_unused_refs(all.get(), nullptr, nullptr, nullptr)) {
            const List list(rest, g_ptr_array_unref);
            QStringList unused;
            for (guint i = 0; i < list->len; ++i)
                unused << name(g_ptr_array_index(list.get(), i));
            if (!unused.isEmpty()) {
                const Ref<FlatpakTransaction> tidy(flatpak_transaction_new_for_installation(all.get(), nullptr, nullptr));
                for (const QString &ref : std::as_const(unused))
                    flatpak_transaction_add_uninstall(tidy.get(), ref.toUtf8(), nullptr);
                flatpak_transaction_run(tidy.get(), nullptr, nullptr);
            }
        }
    }
    return {};
}
