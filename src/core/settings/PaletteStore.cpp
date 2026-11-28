#include "PaletteStore.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QRegularExpression>

#include <algorithm>

#include "Settings.h"

namespace RoomTunes
{

namespace
{

QString kebabToCamel(const QString &key)
{
    QString out;
    out.reserve(key.size());
    bool upper = false;
    for (const QChar ch : key)
    {
        if (ch == QLatin1Char('-') || ch == QLatin1Char('_'))
        {
            upper = !out.isEmpty();
            continue;
        }
        out.append(upper ? ch.toUpper() : ch);
        upper = false;
    }
    return out;
}

} // namespace

PaletteStore::PaletteStore(const QStringList &seedFiles, const QString &directory, QObject *parent)
    : QObject(parent),
      m_directory(directory.isEmpty() ? QDir(configDirectoryPath()).filePath(QStringLiteral("palettes")) : directory)
{
    QDir dir(m_directory);
    if (!dir.exists())
    {
        dir.mkpath(QStringLiteral("."));
        for (const QString &seed : seedFiles)
        {
            const QString target = dir.filePath(QFileInfo(seed).fileName());
            if (QFile::copy(seed, target))
                QFile::setPermissions(target, QFile::ReadOwner | QFile::WriteOwner | QFile::ReadGroup |
                                                  QFile::ReadOther);
        }
    }

    // Editors commonly save by writing a temp file and renaming it over the
    // original, which drops a per-file watch -- reload() re-adds them, and
    // the short debounce coalesces the burst of change notifications.
    m_reloadTimer.setSingleShot(true);
    m_reloadTimer.setInterval(150);
    connect(&m_reloadTimer, &QTimer::timeout, this, &PaletteStore::reload);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, &m_reloadTimer, qOverload<>(&QTimer::start));
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, &m_reloadTimer, qOverload<>(&QTimer::start));

    reload();
}

QUrl PaletteStore::directoryUrl() const
{
    return QUrl::fromLocalFile(m_directory);
}

QVariantMap PaletteStore::parsePalette(const QString &text, const QString &id)
{
    static const QRegularExpression trailingComment(QStringLiteral("\\s+[#;].*$"));

    QString     name;
    QVariantMap light;
    QVariantMap dark;
    QString     section;

    const QStringList lines = text.split(QLatin1Char('\n'));
    for (QString line : lines)
    {
        line = line.trimmed();
        if (line.isEmpty() || line.startsWith(QLatin1Char('#')) || line.startsWith(QLatin1Char(';')))
            continue;

        if (line.startsWith(QLatin1Char('[')) && line.endsWith(QLatin1Char(']')))
        {
            section = line.mid(1, line.size() - 2).trimmed().toLower();
            continue;
        }

        const qsizetype eq = line.indexOf(QLatin1Char('='));
        if (eq <= 0)
            continue;

        const QString key   = line.left(eq).trimmed().toLower();
        QString       value = line.mid(eq + 1).trimmed();
        value.remove(trailingComment);
        if (value.isEmpty())
            continue;

        if (section == QLatin1String("palette"))
        {
            if (key == QLatin1String("name"))
                name = value;
        }
        else if (section == QLatin1String("light"))
        {
            light.insert(kebabToCamel(key), value);
        }
        else if (section == QLatin1String("dark"))
        {
            dark.insert(kebabToCamel(key), value);
        }
    }

    if (light.isEmpty() && dark.isEmpty())
        return {};

    QVariantMap palette;
    palette.insert(QStringLiteral("id"), id);
    palette.insert(QStringLiteral("name"), name.isEmpty() ? id : name);
    if (!light.isEmpty())
        palette.insert(QStringLiteral("light"), light);
    if (!dark.isEmpty())
        palette.insert(QStringLiteral("dark"), dark);
    return palette;
}

void PaletteStore::reload()
{
    QDir dir(m_directory);

    if (!m_watcher.files().isEmpty())
        m_watcher.removePaths(m_watcher.files());
    if (dir.exists() && !m_watcher.directories().contains(m_directory))
        m_watcher.addPath(m_directory);

    QVariantList palettes;
    const QFileInfoList files = dir.entryInfoList({QStringLiteral("*.palette")}, QDir::Files | QDir::Readable);
    for (const QFileInfo &info : files)
    {
        QFile file(info.filePath());
        if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
            continue;
        m_watcher.addPath(info.filePath());

        const QVariantMap palette = parsePalette(QString::fromUtf8(file.readAll()), info.completeBaseName());
        if (!palette.isEmpty())
            palettes.append(palette);
    }

    std::sort(palettes.begin(), palettes.end(), [](const QVariant &a, const QVariant &b) {
        return a.toMap().value(QStringLiteral("name")).toString().compare(
                   b.toMap().value(QStringLiteral("name")).toString(), Qt::CaseInsensitive) < 0;
    });

    if (palettes != m_palettes)
    {
        m_palettes = palettes;
        emit palettesChanged();
    }
}

} // namespace RoomTunes
