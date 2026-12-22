import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Something the Player said, under the same name as its JavaScript event.
@immutable
class CadmorePlayerEvent {
  const CadmorePlayerEvent({
    required this.method,
    this.key = '',
    this.id = '',
    this.altId = '',
    this.title = '',
    this.data = const {},
  });

  /// The event's name, such as `playStart` or `percent_watched`.
  final String method;

  /// The frame's id, given by the Player's embed script.
  final String key;

  /// The Cadmore id of the media.
  final String id;

  /// Your own (alternate) id for the media, or empty.
  final String altId;

  final String title;

  /// Every property of the message, including the ones above and any this
  /// event adds (`time`, `percent`, `speed`, `status`, ...).
  final Map<String, Object?> data;

  /// Messages that only arrange the page around the Player.
  static const _layout = {
    'audioContainerHeight',
    'Modal_Open',
    'Modal_Close',
    'pipRequested',
  };

  /// The event in a message from the Player, or null if it is not one.
  static CadmorePlayerEvent? parse(String message) {
    Object? json;
    try {
      json = jsonDecode(message);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, Object?>) return null;
    final method = json['method'];
    if (method is! String || method.endsWith('_v2')) return null;
    if (_layout.contains(method)) return null;
    String text(String name) => json is Map ? '${json[name] ?? ''}' : '';
    return CadmorePlayerEvent(
      method: method,
      key: text('key'),
      id: text('id'),
      altId: text('altId'),
      title: text('title'),
      data: json,
    );
  }

  @override
  String toString() => 'CadmorePlayerEvent(${jsonEncode(data)})';
}

/// The Player's time stamps, `HH:MM:SS:MSS`.
String formatTimestamp(Duration time) {
  String two(int n) => '$n'.padLeft(2, '0');
  return '${two(time.inHours)}:${two(time.inMinutes % 60)}:'
      '${two(time.inSeconds % 60)}:'
      '${'${time.inMilliseconds % 1000}'.padLeft(3, '0')}';
}

/// Reads `HH:MM:SS:MSS`, or null if it is not one.
Duration? parseTimestamp(String text) {
  final parts = text.split(':').map(int.tryParse).toList();
  if (parts.length != 4 || parts.contains(null)) return null;
  return Duration(
    hours: parts[0]!,
    minutes: parts[1]!,
    seconds: parts[2]!,
    milliseconds: parts[3]!,
  );
}
