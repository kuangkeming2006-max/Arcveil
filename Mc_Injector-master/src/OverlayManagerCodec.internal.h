#pragma once

#include <QByteArray>
#include <QString>
#include <QVariant>

namespace overlay_detail {
bool validSmartHotbarConfig(const QByteArray& packed) noexcept;
QByteArray smartHotbarConfigFromSetting(const QVariant& value);
QString normalizedRgbColor(const QString &value);
QString decodeProtocolToken(const QByteArray &token);
QByteArray encodeProtocolToken(const QString &value);
QString boundedUtf8(QString value, const qsizetype maximumBytes);
bool validConfigName(const QString &name);
}
