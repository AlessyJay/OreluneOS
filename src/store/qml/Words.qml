// The names of categories and filters, and numbers the way people read them
pragma Singleton
import QtQuick

QtObject {
    readonly property var categories: [
        { id: "games", symbol: "gamepad", name: i18nd("orelune", "Games"), kinds: [
            { id: "ArcadeGame", name: i18nd("orelune", "Arcade") }, { id: "ActionGame", name: i18nd("orelune", "Action") }, { id: "AdventureGame", name: i18nd("orelune", "Adventure") },
            { id: "StrategyGame", name: i18nd("orelune", "Strategy") }, { id: "LogicGame", name: i18nd("orelune", "Puzzles") }, { id: "BoardGame", name: i18nd("orelune", "Board games") },
            { id: "CardGame", name: i18nd("orelune", "Cards") }, { id: "Simulation", name: i18nd("orelune", "Simulation") }, { id: "RolePlaying", name: i18nd("orelune", "Role-playing") },
            { id: "KidsGame", name: i18nd("orelune", "For children") }, { id: "Emulator", name: i18nd("orelune", "Old consoles") }] },
        { id: "create", symbol: "palette", name: i18nd("orelune", "Create"), kinds: [
            { id: "Photography", name: i18nd("orelune", "Photos") }, { id: "2DGraphics", name: i18nd("orelune", "Drawing") }, { id: "VectorGraphics", name: i18nd("orelune", "Vector graphics") },
            { id: "3DGraphics", name: "3D" }, { id: "AudioVideoEditing", name: i18nd("orelune", "Video and sound editing") }] },
        { id: "media", symbol: "play", name: i18nd("orelune", "Music and video"), kinds: [
            { id: "Music", name: i18nd("orelune", "Music") }, { id: "Player", name: i18nd("orelune", "Players") }, { id: "TV", name: "TV" },
            { id: "Recorder", name: i18nd("orelune", "Recording") }, { id: "Midi", name: "MIDI" }] },
        { id: "internet", symbol: "globe", name: i18nd("orelune", "Internet"), kinds: [
            { id: "WebBrowser", name: i18nd("orelune", "Browsers") }, { id: "InstantMessaging", name: i18nd("orelune", "Messages") }, { id: "Email", name: i18nd("orelune", "Email") },
            { id: "VideoConference", name: i18nd("orelune", "Video calls") }, { id: "FileTransfer", name: i18nd("orelune", "Downloads") }, { id: "Feed", name: i18nd("orelune", "News") },
            { id: "RemoteAccess", name: i18nd("orelune", "Remote control") }] },
        { id: "work", symbol: "briefcase", name: i18nd("orelune", "Work"), kinds: [
            { id: "WordProcessor", name: i18nd("orelune", "Writing") }, { id: "Spreadsheet", name: i18nd("orelune", "Tables") }, { id: "Presentation", name: i18nd("orelune", "Presentations") },
            { id: "Calendar", name: i18nd("orelune", "Calendars") }, { id: "ProjectManagement", name: i18nd("orelune", "Tasks and projects") }, { id: "Finance", name: i18nd("orelune", "Money") }] },
        { id: "learn", symbol: "book", name: i18nd("orelune", "Learn"), kinds: [
            { id: "Languages", name: i18nd("orelune", "Languages") }, { id: "Math", name: i18nd("orelune", "Mathematics") }, { id: "Astronomy", name: i18nd("orelune", "Astronomy") },
            { id: "Geography", name: i18nd("orelune", "Geography") }, { id: "Physics", name: i18nd("orelune", "Physics") }, { id: "Chemistry", name: i18nd("orelune", "Chemistry") }] },
        { id: "develop", symbol: "code", name: i18nd("orelune", "Develop"), kinds: [
            { id: "IDE", name: i18nd("orelune", "Programming") }, { id: "TextEditor", name: i18nd("orelune", "Text editors") }, { id: "WebDevelopment", name: i18nd("orelune", "Websites") },
            { id: "Database", name: i18nd("orelune", "Databases") }, { id: "RevisionControl", name: i18nd("orelune", "Version control") }, { id: "Electronics", name: i18nd("orelune", "Electronics") }] },
        { id: "tools", symbol: "wrench", name: i18nd("orelune", "Tools"), kinds: [
            { id: "Security", name: i18nd("orelune", "Security") }, { id: "FileTools", name: i18nd("orelune", "Files") }, { id: "Archiving", name: i18nd("orelune", "Archives") },
            { id: "Calculator", name: i18nd("orelune", "Calculators") }, { id: "Clock", name: i18nd("orelune", "Clocks") }, { id: "Monitor", name: i18nd("orelune", "System monitors") },
            { id: "TerminalEmulator", name: i18nd("orelune", "Terminals") }] }
    ]
    // Filters that are on or off
    readonly property var switches: [
        { key: "offline", symbol: "offline", name: i18nd("orelune", "Works offline") },
        { key: "private", symbol: "lock", name: i18nd("orelune", "Can't see your files") },
        { key: "verified", symbol: "verified", name: i18nd("orelune", "From its real makers") },
        { key: "open", symbol: "code", name: i18nd("orelune", "Open source") },
        { key: "language", symbol: "letter", name: i18nd("orelune", "In my language") },
        { key: "missing", symbol: "add", name: i18nd("orelune", "Not installed yet") }
    ]
    // Filters with a value
    readonly property var choices: [
        { key: "size", name: i18nd("orelune", "Download size"), values: [10, 50, 200, 1000].map(n => ({ value: n, name: i18nd("orelune", "Up to %1", size(n * 1000000)) })) },
        { key: "stars", name: i18nd("orelune", "Rating"), values: [3, 4].map(n => ({ value: n, name: i18nd("orelune", "%1 stars or more", n) })) },
        { key: "age", name: i18nd("orelune", "Suitable for"), values: [3, 7, 12, 16].map(n => ({ value: n, name: i18nd("orelune", "Age %1 and up", n) })) },
        { key: "days", name: i18nd("orelune", "Updated"), values: [{ value: 31, name: i18nd("orelune", "In the last month") }, { value: 183, name: i18nd("orelune", "In the last six months") }, { value: 366, name: i18nd("orelune", "In the last year") }] },
        { key: "source", name: i18nd("orelune", "Comes from"), values: [{ value: "flathub", name: "Flathub" }, { value: "ubuntu", name: "Ubuntu" }] }
    ]
    readonly property var orders: [
        { id: "match", name: i18nd("orelune", "Best match") }, { id: "popular", name: i18nd("orelune", "Most popular") }, { id: "rating", name: i18nd("orelune", "Best rated") },
        { id: "new", name: i18nd("orelune", "New in the store") }, { id: "updated", name: i18nd("orelune", "Recently updated") },
        { id: "size", name: i18nd("orelune", "Smallest first") }, { id: "name", name: i18nd("orelune", "Name") }
    ]

    function category(id) { return categories.find(one => one.id === id) ?? null; }
    function filterName(key, value) {
        if (key === "category") return category(value)?.name ?? value;
        const one = switches.find(filter => filter.key === key);
        return one ? one.name : choices.find(filter => filter.key === key)?.values.find(choice => choice.value === value)?.name ?? "";
    }
    function size(bytes) { return bytes > 0 ? Qt.locale().formattedDataSize(bytes, bytes < 1e9 ? 0 : 1, Locale.DataSizeSIFormat) : ""; }
    function count(n) {
        const short_ = n >= 1e6 ? [n / 1e6, "M"] : n >= 1e4 ? [n / 1e3, "K"] : [n, ""];
        return short_[0].toLocaleString(Qt.locale(), "f", short_[1] === "M" ? 1 : 0) + short_[1];
    }
    function day(date) { return date.toLocaleDateString(Qt.locale(), Qt.locale().dateFormat(Locale.LongFormat).replace(/[,\s]*dddd[^dMy]*/, "")); }
    readonly property var folders: ({ download: i18nd("orelune", "Your downloads"), documents: i18nd("orelune", "Your documents"), pictures: i18nd("orelune", "Your pictures"),
        music: i18nd("orelune", "Your music"), videos: i18nd("orelune", "Your videos"), desktop: i18nd("orelune", "Your desktop") })
    // What an app can reach, in plain words. level: 0 good, 1 worth knowing, 2 a lot
    function access(offer) {
        if (!offer.flathub)
            return [{ symbol: "folder", level: 1, text: i18nd("orelune", "Everything that you can reach"), more: i18nd("orelune", "Apps from %1 aren't kept apart from the system. Its team checks and looks after them.", offer.source) }];
        const has = what => offer.access.includes(what), list = [];
        if (has("system")) list.push({ symbol: "shield-warning", level: 2, text: i18nd("orelune", "The whole system"), more: i18nd("orelune", "It can start other programs. Only use it if you trust its makers.") });
        if (has("files")) list.push({ symbol: "folder", level: 1, text: i18nd("orelune", "All your files") });
        offer.access.filter(what => what.startsWith("folder:")).forEach(what => list.push({ symbol: "folder", level: 1, text: folders[what.slice(7)] ?? what.slice(7) }));
        if (!has("system") && !has("files")) list.push({ symbol: "lock", level: 0, text: list.length ? i18nd("orelune", "Otherwise only files that you open with it") : i18nd("orelune", "Only files that you open with it") });
        if (has("internet")) list.push({ symbol: "globe", level: 1, text: i18nd("orelune", "The internet") });
        else if (!has("system")) list.push({ symbol: "offline", level: 0, text: i18nd("orelune", "It never goes online") });
        if (has("devices")) list.push({ symbol: "camera", level: 1, text: i18nd("orelune", "Camera, controllers and other devices") });
        if (has("sound")) list.push({ symbol: "headphones", level: 1, text: i18nd("orelune", "Speakers and microphone") });
        return list;
    }
}
