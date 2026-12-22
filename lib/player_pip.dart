import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Picture in picture, done by the app itself (see MainActivity.kt). Android
/// only for now.
class PlayerPip {
  static const _channel = MethodChannel('media.cadmore/pip');

  /// True while the app is in the small floating window.
  static final floating = ValueNotifier<bool>(false);

  /// The floating window's play and pause buttons. Closing it also pauses.
  static VoidCallback? onPlay;
  static VoidCallback? onPause;

  static Future<bool> isSupported() async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'floating') floating.value = call.arguments as bool;
      if (call.method == 'play') onPlay?.call();
      if (call.method == 'pause') onPause?.call();
    });
    return await _channel.invokeMethod<bool>('isSupported') ?? false;
  }

  /// Whether leaving the app should float it.
  static Future<void> setPlaying(bool playing) =>
      _channel.invokeMethod('setPlaying', playing);

  static Future<void> enter() => _channel.invokeMethod('enter');
}
