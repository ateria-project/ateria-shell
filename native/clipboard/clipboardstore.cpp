#include "clipboardstore.h"

#include <QBuffer>
#include <QCryptographicHash>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QImageReader>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QSet>
#include <QStandardPaths>

namespace {
constexpr int HistorySchema = 1;
const QString TextKind = QStringLiteral("text");
const QString ImageKind = QStringLiteral("image");
const QString IndexName = QStringLiteral("history.json");

QByteArray hashOf(const QByteArray &data)
{
    return QCryptographicHash::hash(data, QCryptographicHash::Sha256).toHex();
}

// Single-line preview for text entries. The width matches what the previous
// cliphist-based history displayed.
QString textPreview(const QString &text)
{
    return text.left(512).simplified().left(100);
}

QString humanSize(qint64 bytes)
{
    if (bytes < 1024)
        return QStringLiteral("%1 B").arg(bytes);

    const double kib = double(bytes) / 1024.0;
    if (kib < 1024.0)
        return QStringLiteral("%1 KiB").arg(QString::number(kib, 'f', kib < 10.0 ? 1 : 0));

    const double mib = kib / 1024.0;
    return QStringLiteral("%1 MiB").arg(QString::number(mib, 'f', mib < 10.0 ? 1 : 0));
}

// Keeps the shape cliphist used to print for binary entries so the search
// index and existing UI copy keep working.
QString imagePreview(const ClipboardEntry &entry)
{
    return QStringLiteral("[[ binary data %1 png %2x%3 ]]")
        .arg(humanSize(entry.bytes))
        .arg(entry.width)
        .arg(entry.height);
}
} // namespace

ClipboardStore::ClipboardStore(QString directory)
    : m_directory(QDir(directory).absolutePath())
{
    QDir().mkpath(m_directory);
    load();
}

QString ClipboardStore::defaultDirectory()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation)
        + QStringLiteral("/ateria/clipboard");
}

QString ClipboardStore::directory() const
{
    return m_directory;
}

bool ClipboardStore::available() const
{
    return QFileInfo(m_directory).isWritable();
}

QString ClipboardStore::lastError() const
{
    return m_lastError;
}

void ClipboardStore::clearLastError()
{
    m_lastError.clear();
}

QVariantList ClipboardStore::entries() const
{
    QVariantList list;
    list.reserve(m_entries.size());
    for (const ClipboardEntry &entry : m_entries) {
        QVariantMap map;
        map.insert(QStringLiteral("id"), entry.id);
        map.insert(QStringLiteral("kind"), entry.kind);
        if (entry.kind == ImageKind) {
            map.insert(QStringLiteral("preview"), imagePreview(entry));
            map.insert(QStringLiteral("mediaFormat"), QStringLiteral("png"));
            map.insert(QStringLiteral("mediaSize"), humanSize(entry.bytes));
            map.insert(QStringLiteral("mediaWidth"), entry.width);
            map.insert(QStringLiteral("mediaHeight"), entry.height);
        } else {
            map.insert(QStringLiteral("preview"), textPreview(entry.text));
            map.insert(QStringLiteral("mediaFormat"), QString());
            map.insert(QStringLiteral("mediaSize"), QString());
            map.insert(QStringLiteral("mediaWidth"), 0);
            map.insert(QStringLiteral("mediaHeight"), 0);
        }
        list.append(map);
    }
    return list;
}

int ClipboardStore::count() const
{
    return int(m_entries.size());
}

std::optional<ClipboardEntry> ClipboardStore::entry(qint64 id) const
{
    const int index = indexOf(id);
    if (index < 0)
        return std::nullopt;
    return m_entries.at(index);
}

bool ClipboardStore::addText(const QString &text)
{
    clearLastError();
    if (text.isEmpty())
        return false;

    const QByteArray hash = hashOf(text.toUtf8());
    const int duplicate = indexOfHash(hash);
    if (duplicate >= 0)
        removeAt(duplicate, true);

    ClipboardEntry entry;
    entry.id = m_nextId++;
    entry.kind = TextKind;
    entry.text = text;
    entry.hash = hash;
    entry.created = QDateTime::currentMSecsSinceEpoch();
    m_entries.prepend(entry);

    prune();
    save();
    return true;
}

bool ClipboardStore::addImage(const QImage &image)
{
    clearLastError();
    if (image.isNull()) {
        m_lastError = QStringLiteral("The clipboard image is empty.");
        return false;
    }

    QByteArray png;
    QBuffer buffer(&png);
    if (!buffer.open(QIODevice::WriteOnly) || !image.save(&buffer, "PNG")) {
        m_lastError = QStringLiteral("The clipboard image could not be encoded.");
        return false;
    }

    return insertImage(png, image.width(), image.height());
}

bool ClipboardStore::addImageData(const QByteArray &data)
{
    clearLastError();
    if (data.isEmpty()) {
        m_lastError = QStringLiteral("The clipboard image is empty.");
        return false;
    }

    // The payload normally comes from the source application as valid PNG.
    // Read only the header for the dimensions; the thumbnail provider decodes
    // the image later if it is shown.
    QBuffer buffer;
    buffer.setData(data);
    int width = 0;
    int height = 0;
    if (buffer.open(QIODevice::ReadOnly)) {
        QImageReader reader(&buffer);
        const QSize size = reader.size();
        width = size.width();
        height = size.height();
    }

    return insertImage(data, width, height);
}

bool ClipboardStore::insertImage(const QByteArray &png, int width, int height)
{
    const QByteArray hash = hashOf(png);
    const int duplicate = indexOfHash(hash);
    if (duplicate >= 0)
        removeAt(duplicate, true);

    ClipboardEntry entry;
    entry.id = m_nextId++;
    entry.kind = ImageKind;
    entry.file = QString::number(entry.id) + QStringLiteral(".png");
    entry.width = width;
    entry.height = height;
    entry.bytes = png.size();
    entry.hash = hash;
    entry.created = QDateTime::currentMSecsSinceEpoch();

    QSaveFile file(filePath(entry.file));
    if (!file.open(QIODevice::WriteOnly) || file.write(png) != png.size()
        || !file.commit()) {
        m_lastError = QStringLiteral("The clipboard image could not be saved.");
        return false;
    }

    m_entries.prepend(entry);
    prune();
    save();
    return true;
}

bool ClipboardStore::touch(qint64 id)
{
    clearLastError();
    const int index = indexOf(id);
    if (index < 0)
        return false;

    ClipboardEntry entry = m_entries.takeAt(index);
    entry.created = QDateTime::currentMSecsSinceEpoch();
    m_entries.prepend(entry);
    save();
    return true;
}

bool ClipboardStore::remove(qint64 id)
{
    clearLastError();
    const int index = indexOf(id);
    if (index < 0)
        return false;

    removeAt(index, true);
    save();
    return true;
}

void ClipboardStore::clear()
{
    clearLastError();
    for (const ClipboardEntry &entry : std::as_const(m_entries)) {
        if (entry.kind == ImageKind && !entry.file.isEmpty())
            QFile::remove(filePath(entry.file));
    }
    m_entries.clear();
    save();
}

QString ClipboardStore::imagePath(qint64 id) const
{
    return filePath(QString::number(id) + QStringLiteral(".png"));
}

void ClipboardStore::setMaximumEntries(int maximum)
{
    m_maximumEntries = qMax(0, maximum);
    prune();
}

void ClipboardStore::setMaximumImageBytes(qint64 maximum)
{
    m_maximumImageBytes = qMax(0, maximum);
    prune();
}

void ClipboardStore::load()
{
    QFile index(filePath(IndexName));
    if (!index.exists())
        return;

    if (!index.open(QIODevice::ReadOnly)) {
        m_lastError = QStringLiteral("Clipboard history could not be read.");
        return;
    }

    QJsonParseError error;
    const QJsonDocument document = QJsonDocument::fromJson(index.readAll(), &error);
    const QJsonObject root = document.object();
    if (error.error != QJsonParseError::NoError || !document.isObject()
        || root.value(QStringLiteral("schema")).toInt() != HistorySchema) {
        // Keep the damaged file for inspection instead of silently
        // overwriting it on the next save.
        index.close();
        QFile::rename(index.fileName(), index.fileName() + QStringLiteral(".corrupt"));
        m_lastError = QStringLiteral("Clipboard history was invalid and has been reset.");
        return;
    }

    m_nextId = qMax<qint64>(1, qint64(root.value(QStringLiteral("nextId")).toDouble()));
    const QJsonArray stored = root.value(QStringLiteral("entries")).toArray();
    for (const QJsonValue &value : stored) {
        const QJsonObject object = value.toObject();
        ClipboardEntry entry;
        entry.id = qint64(object.value(QStringLiteral("id")).toDouble());
        entry.kind = object.value(QStringLiteral("kind")).toString();
        entry.created = qint64(object.value(QStringLiteral("created")).toDouble());
        entry.hash = object.value(QStringLiteral("hash")).toString().toLatin1();
        if (entry.id <= 0)
            continue;

        if (entry.kind == ImageKind) {
            entry.file = object.value(QStringLiteral("file")).toString();
            entry.width = object.value(QStringLiteral("width")).toInt();
            entry.height = object.value(QStringLiteral("height")).toInt();
            entry.bytes = qint64(object.value(QStringLiteral("bytes")).toDouble());
            if (entry.file.isEmpty()
                || QFileInfo(entry.file).fileName() != entry.file
                || !QFileInfo::exists(filePath(entry.file))) {
                continue;
            }
        } else {
            entry.kind = TextKind;
            entry.text = object.value(QStringLiteral("text")).toString();
        }
        m_entries.append(entry);
        m_nextId = qMax(m_nextId, entry.id + 1);
    }

    // Drop image files that no entry references anymore.
    QSet<QString> referencedFiles;
    referencedFiles.reserve(m_entries.size());
    for (const ClipboardEntry &entry : std::as_const(m_entries)) {
        if (entry.kind == ImageKind && !entry.file.isEmpty())
            referencedFiles.insert(entry.file);
    }
    QDir directory(m_directory);
    const QStringList files = directory.entryList({QStringLiteral("*.png")}, QDir::Files);
    for (const QString &name : files) {
        if (!referencedFiles.contains(name))
            directory.remove(name);
    }
}

bool ClipboardStore::save()
{
    QJsonArray stored;
    for (const ClipboardEntry &entry : std::as_const(m_entries)) {
        QJsonObject object;
        object.insert(QStringLiteral("id"), double(entry.id));
        object.insert(QStringLiteral("kind"), entry.kind);
        object.insert(QStringLiteral("created"), double(entry.created));
        object.insert(QStringLiteral("hash"), QString::fromLatin1(entry.hash));
        if (entry.kind == ImageKind) {
            object.insert(QStringLiteral("file"), entry.file);
            object.insert(QStringLiteral("width"), entry.width);
            object.insert(QStringLiteral("height"), entry.height);
            object.insert(QStringLiteral("bytes"), double(entry.bytes));
        } else {
            object.insert(QStringLiteral("text"), entry.text);
        }
        stored.append(object);
    }

    QJsonObject root;
    root.insert(QStringLiteral("schema"), HistorySchema);
    root.insert(QStringLiteral("nextId"), double(m_nextId));
    root.insert(QStringLiteral("entries"), stored);

    QSaveFile file(filePath(IndexName));
    if (!file.open(QIODevice::WriteOnly)
        || file.write(QJsonDocument(root).toJson(QJsonDocument::Compact)) <= 0
        || !file.commit()) {
        m_lastError = QStringLiteral("Clipboard history could not be saved.");
        return false;
    }
    return true;
}

void ClipboardStore::prune()
{
    if (m_maximumEntries > 0) {
        while (m_entries.size() > m_maximumEntries)
            removeAt(int(m_entries.size()) - 1, true);
    }

    if (m_maximumImageBytes > 0) {
        qint64 totalBytes = imageBytes();
        while (totalBytes > m_maximumImageBytes) {
            int oldestImage = -1;
            for (int i = int(m_entries.size()) - 1; i >= 0; --i) {
                if (m_entries.at(i).kind == ImageKind) {
                    oldestImage = i;
                    break;
                }
            }
            if (oldestImage < 0)
                break;
            totalBytes -= m_entries.at(oldestImage).bytes;
            removeAt(oldestImage, true);
        }
    }
}

qint64 ClipboardStore::imageBytes() const
{
    qint64 total = 0;
    for (const ClipboardEntry &entry : m_entries) {
        if (entry.kind == ImageKind)
            total += entry.bytes;
    }
    return total;
}

int ClipboardStore::indexOf(qint64 id) const
{
    for (int i = 0; i < m_entries.size(); ++i) {
        if (m_entries.at(i).id == id)
            return i;
    }
    return -1;
}

int ClipboardStore::indexOfHash(const QByteArray &hash) const
{
    for (int i = 0; i < m_entries.size(); ++i) {
        if (m_entries.at(i).hash == hash)
            return i;
    }
    return -1;
}

void ClipboardStore::removeAt(int index, bool deleteFile)
{
    const ClipboardEntry entry = m_entries.takeAt(index);
    if (deleteFile && entry.kind == ImageKind && !entry.file.isEmpty())
        QFile::remove(filePath(entry.file));
}

QString ClipboardStore::filePath(const QString &name) const
{
    return m_directory + QLatin1Char('/') + name;
}
