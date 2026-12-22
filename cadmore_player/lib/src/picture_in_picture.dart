import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Picture in picture, done by the app itself because Android's web view has
/// none: the whole app floats in a small window. Android only.
class CadmorePictureInPicture {
  static const _channel = MethodChannel('media.cadmore/player_pip');

  /// True while the app is in the small floating window. Hide everything except
  /// the player while it is.
  static ValueListenable<bool> get floating => _floating;
  static final _floating = ValueNotifier<bool>(false);

  /// The player that is playing in the floating window.
  static VoidCallback? onPlay;
  static VoidCallback? onPause;

  static _Metrics? _metrics;

  /// Whether this app can float: an Android device that has picture in
  /// picture, and an activity that declares `supportsPictureInPicture`.
  static Future<bool> isSupported() async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'play') onPlay?.call();
      if (call.method == 'pause') onPause?.call();
    });
    // Floating and coming back both change the window's size.
    if (_metrics == null) {
      _metrics = _Metrics();
      WidgetsBinding.instance.addObserver(_metrics!);
    }
    return await _channel.invokeMethod<bool>('isSupported') ?? false;
  }

  /// Whether leaving the app should float it.
  static Future<void> setPlaying(bool playing) =>
      _channel.invokeMethod('setPlaying', playing);

  static Future<void> enter() => _channel.invokeMethod('enter');

  static Future<void> _check() async {
    _floating.value = await _channel.invokeMethod<bool>('isFloating') ?? false;
  }
}

class _Metrics extends WidgetsBindingObserver {
  @override
  void didChangeMetrics() => CadmorePictureInPicture._check();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      CadmorePictureInPicture._check();
}
