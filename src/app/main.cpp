#include <memory>

#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QUrl>
#include <qqml.h>

#include "Logging.h"
#include "demo/DemoMode.h"
#include "desktop/chrome/PlatformChrome.h"
#include "desktop/chrome/WindowsChrome.h"
#include "desktop/zoom/UiZoom.h"
#include "models/GroupedZoneModel.h"
#include "models/MusicServiceListModel.h"
#include "models/QueueModel.h"
#include "models/SonosPlaylistModel.h"
#include "models/RecentlyPlayedModel.h"
#include "settings/AppSettings.h"
#include "settings/PaletteStore.h"
#include "settings/BrowseHistoryStore.h"
#include "settings/Settings.h"
#include "ui/RoundedImage.h"
#include "ui/ZoomWheelFilter.h"
#include "version.h"
#include "zone/Household.h"

using namespace RoomTunes;

int main(int argc, char *argv[])
{
    installLogMessagePattern();

    QGuiApplication app(argc, argv);
    app.setApplicationDisplayName(QStringLiteral("Room Tunes"));
    app.setApplicationVersion(QStringLiteral(PRODUCT_VERSION_STRING));
#ifndef Q_OS_WIN
    app.setWindowIcon(QIcon(QStringLiteral(":/qt/qml/RoomTunes/resources/icons/app.png")));
#endif
    logStartupBanner(QStringLiteral("RoomTunes"));
    configureApplicationSettings();

    // Without an explicit style, Qt Quick Controls auto-selects a native
    // one on each platform (e.g. "Windows" here) -- native styles draw
    // controls like ScrollBar/ComboBox with their own OS-native chrome and
    // *ignore* custom background/contentItem overrides entirely (confirmed
    // directly: SlimScrollBar.qml's restyling had zero visible effect,
    // still showing a native track+arrows scrollbar). "Basic" is the one
    // QQC2 style that's a plain QML reference implementation respecting
    // every control's own background/contentItem, which this app relies on
    // throughout (ScrollBar here, but also Button/TextField/BusyIndicator/
    // Popup wherever they're used directly rather than via one of this
    // app's own hand-built components).
    QQuickStyle::setStyle(QStringLiteral("Basic"));
    qmlRegisterType<RoundedImage>("RoomTunes", 1, 0, "RoundedImage");
    qmlRegisterType<SonosPlaylistModel>("RoomTunes", 1, 0, "SonosPlaylistModel");

    Household             household;
    AppSettings           appSettings;
    PaletteStore          paletteStore({QStringLiteral(":/qt/qml/RoomTunes/resources/palettes/catch22.palette")});
    BrowseHistoryStore    browseHistory;
    GroupedZoneModel      groupsModel(&household);
    MusicServiceListModel musicServiceModel(&household, &browseHistory);
    RecentlyPlayedModel   recentlyPlayedModel(&household);

    // `--demo [scenario.json]`: fake rooms in a scripted state, for screen
    // captures (see DemoMode). Rooms come from the scenario, music
    // services and queue contents from the real household.
    std::unique_ptr<DemoMode> demoMode;
    const QStringList         args      = app.arguments();
    const qsizetype           demoIndex = args.indexOf(QStringLiteral("--demo"));
    if (demoIndex > 0)
    {
        const QString requested =
            demoIndex + 1 < args.size() && !args.at(demoIndex + 1).startsWith(QLatin1Char('-')) ? args.at(demoIndex + 1)
                                                                                             : QString();
        const QString path = DemoMode::scenarioPath(requested);
        DemoScenario  scenario;
        QString       error;
        if (!DemoMode::loadScenario(path, &scenario, &error))
        {
            qCritical().noquote() << "demo scenario" << path << ":" << error;
            return 1;
        }
        qInfo().noquote() << "demo mode, scenario" << path;
        demoMode = std::make_unique<DemoMode>(&household, std::move(scenario));
        recentlyPlayedModel.enterDemoMode();
        QObject::connect(demoMode.get(), &DemoMode::recentlyPlayedLoaded, &recentlyPlayedModel,
                         &RecentlyPlayedModel::setDemoEntries);
        musicServiceModel.setServiceFilter(demoMode->scenario().services);

        // Main.qml restores the last selected room at startup.
        const QString selectedUdn = demoMode->udnForRoom(demoMode->scenario().selected);
        if (!selectedUdn.isEmpty())
            appSettings.setLastSelectedZoneUdn(selectedUdn);
    }

    household.startDiscovery();

    // Whole-UI zoom: Ctrl+wheel here, applied as the windows' device pixel
    // ratio (see UiZoom.h) -- set before the window exists, so it opens
    // at the saved zoom.
    ZoomWheelFilter zoomWheelFilter(&appSettings);
    app.installEventFilter(&zoomWheelFilter);
    UiZoom::apply(appSettings.uiZoom());
    QObject::connect(&appSettings, &AppSettings::uiZoomChanged, &app,
                     [&appSettings]() { UiZoom::apply(appSettings.uiZoom()); });

    PlatformChrome platformChrome;
    QueueModel     queueModel;

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("appSettings"), &appSettings);
    engine.rootContext()->setContextProperty(QStringLiteral("paletteStore"), &paletteStore);
    engine.rootContext()->setContextProperty(QStringLiteral("household"), &household);
    engine.rootContext()->setContextProperty(QStringLiteral("browseHistory"), &browseHistory);
    engine.rootContext()->setContextProperty(QStringLiteral("groupsModel"), &groupsModel);
    engine.rootContext()->setContextProperty(QStringLiteral("musicServiceModel"), &musicServiceModel);
    engine.rootContext()->setContextProperty(QStringLiteral("recentlyPlayedModel"), &recentlyPlayedModel);
    engine.rootContext()->setContextProperty(QStringLiteral("PlatformChrome"), &platformChrome);
    engine.rootContext()->setContextProperty(QStringLiteral("queueModel"), &queueModel);
    engine.rootContext()->setContextProperty(QStringLiteral("appVersion"), QStringLiteral(PRODUCT_VERSION_STRING));
    // About dialog's "Config" row.
    engine.rootContext()->setContextProperty(QStringLiteral("configDirUrl"),
                                             QUrl::fromLocalFile(configDirectoryPath()));

    QObject::connect(
        &engine, &QQmlApplicationEngine::objectCreationFailed, &app,
        []() {
            QCoreApplication::exit(-1);
        },
        Qt::QueuedConnection);

    engine.loadFromModule("RoomTunes", "Main");

    // Main.qml starts with visible: false so the WM_NCCALCSIZE filter is
    // attached before the window's first paint -- otherwise the native
    // title bar flashes on screen for one frame before collapsing.
    const auto rootObjects = engine.rootObjects();
    if (!rootObjects.isEmpty())
    {
        if (auto *window = qobject_cast<QQuickWindow *>(rootObjects.first()))
        {
#ifdef Q_OS_WIN
            installWindowsChrome(window);
#endif
            window->setVisible(true);
        }
    }

    return app.exec();
}
