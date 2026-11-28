#include "settings/PaletteStore.h"

#include <QFile>
#include <QSignalSpy>
#include <QTemporaryDir>
#include <QTest>

using namespace RoomTunes;

class PaletteStoreTests : public QObject
{
    Q_OBJECT

  private slots:
    void parsesSectionsCommentsAndKebabKeys()
    {
        const QString text = QStringLiteral("# leading comment\n"
                                            "; another\n"
                                            "[palette]\n"
                                            "name=Catch22\n"
                                            "\n"
                                            "[dark]\n"
                                            "base=#2C2632\n"
                                            "text = #FFE5CD   # trailing comment\n"
                                            "text-tertiary=#91889B\n"
                                            "empty=\n");
        const QVariantMap p = PaletteStore::parsePalette(text, QStringLiteral("catch22"));

        QCOMPARE(p.value(QStringLiteral("id")).toString(), QStringLiteral("catch22"));
        QCOMPARE(p.value(QStringLiteral("name")).toString(), QStringLiteral("Catch22"));
        QVERIFY(!p.contains(QStringLiteral("light")));

        const QVariantMap dark = p.value(QStringLiteral("dark")).toMap();
        QCOMPARE(dark.value(QStringLiteral("base")).toString(), QStringLiteral("#2C2632"));
        QCOMPARE(dark.value(QStringLiteral("text")).toString(), QStringLiteral("#FFE5CD"));
        QCOMPARE(dark.value(QStringLiteral("textTertiary")).toString(), QStringLiteral("#91889B"));
        QVERIFY(!dark.contains(QStringLiteral("empty")));
    }

    void nameFallsBackToIdAndEmptyFileIsRejected()
    {
        const QVariantMap p = PaletteStore::parsePalette(QStringLiteral("[LIGHT]\nbase=#ffffff\n"), QStringLiteral("x"));
        QCOMPARE(p.value(QStringLiteral("name")).toString(), QStringLiteral("x"));
        QVERIFY(p.contains(QStringLiteral("light")));

        QVERIFY(PaletteStore::parsePalette(QStringLiteral("[palette]\nname=Nothing\n"), QStringLiteral("n")).isEmpty());
    }

    void seedsMissingDirectoryAndReloads()
    {
        QTemporaryDir tmp;
        QVERIFY(tmp.isValid());
        const QString seed = tmp.filePath(QStringLiteral("seed.palette"));
        {
            QFile f(seed);
            QVERIFY(f.open(QIODevice::WriteOnly));
            f.write("[palette]\nname=Seed\n[dark]\nbase=#000000\n");
        }

        const QString dir = tmp.filePath(QStringLiteral("palettes"));
        PaletteStore  store({seed}, dir);
        QCOMPARE(store.palettes().size(), 1);
        QCOMPARE(store.palettes().first().toMap().value(QStringLiteral("name")).toString(), QStringLiteral("Seed"));

        QSignalSpy spy(&store, &PaletteStore::palettesChanged);
        {
            QFile f(dir + QStringLiteral("/another.palette"));
            QVERIFY(f.open(QIODevice::WriteOnly));
            f.write("[light]\nbase=#ffffff\n");
        }
        store.reload();
        QCOMPARE(spy.count(), 1);
        QCOMPARE(store.palettes().size(), 2);
    }
};

QTEST_GUILESS_MAIN(PaletteStoreTests)

#include "palette_store_tests.moc"
