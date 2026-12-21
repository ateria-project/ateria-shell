#pragma once

#include <QByteArray>
#include <QImage>
#include <QList>
#include <QString>
#include <QVariantList>

#include <optional>

// One clipboard history entry. Text entries keep their content inline; image
// entries point at a PNG file next to the index.
struct ClipboardEntry
{
    qint64 id = 0;
    QString kind; // "text" or "image"
    QString text;
    QString file;
    int width = 0;
    int height = 0;
    qint64 bytes = 0;
    qint64 created = 0;
    QByteArray hash;
};

// Persistent clipboard history. The index is a JSON file with the newest
// entry first; image payloads are PNG files in the same directory. Every
// operation is synchronous. The history is effectively unbounded for text,
// while images are pruned against a byte budget.
class ClipboardStore
{
public:
    // Text history is kept effectively forever; images stay under a byte
    // budget so screenshots cannot grow the cache without bound.
    static constexpr int DefaultMaximumEntries = 100000;
    static constexpr qint64 DefaultMaximumImageBytes = 32LL * 1024 * 1024;

    explicit ClipboardStore(QString directory = defaultDirectory());

    static QString defaultDirectory();

    QString directory() const;
    bool available() const;
    QString lastError() const;
    void clearLastError();

    QVariantList entries() const;
    int count() const;
    std::optional<ClipboardEntry> entry(qint64 id) const;

    // These return true when the history changed. Duplicates are removed and
    // re-added at the front so the newest copy wins.
    bool addText(const QString &text);
    bool addImage(const QImage &image);
    // Store already-encoded PNG data, such as the image/png payload the
    // source application put on the clipboard, without re-encoding it.
    bool addImageData(const QByteArray &data);
    bool touch(qint64 id);
    bool remove(qint64 id);
    void clear();

    QString imagePath(qint64 id) const;

    void setMaximumEntries(int maximum);
    void setMaximumImageBytes(qint64 maximum);

private:
    void load();
    bool save();
    bool insertImage(const QByteArray &png, int width, int height);
    void prune();
    qint64 imageBytes() const;
    int indexOf(qint64 id) const;
    int indexOfHash(const QByteArray &hash) const;
    void removeAt(int index, bool deleteFile);
    QString filePath(const QString &name) const;

    QString m_directory;
    QList<ClipboardEntry> m_entries;
    qint64 m_nextId = 1;
    int m_maximumEntries = DefaultMaximumEntries;
    qint64 m_maximumImageBytes = DefaultMaximumImageBytes;
    QString m_lastError;
};
