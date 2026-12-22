import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'player_pip.dart';

/// The Cadmore Player in a web view, with the per-platform settings video needs.
class PlayerView extends StatefulWidget {
  const PlayerView({super.key, required this.url});

  final Uri url;

  @override
  State<PlayerView> createState() => _PlayerViewState();
}

class _PlayerViewState extends State<PlayerView> {
  late final WebViewController _controller;
  final _fullscreen = OverlayPortalController();
  Widget? _fullscreenVideo;
  VoidCallback? _exitFullscreen;
  String? _error;

  // The room the Player has (the web view's height), and what it was last told.
  double? _roomHeight;
  int? _sentHeight;
  bool _pageReady = false;
  Timer? _settle;

  // Whether the app can float, which the Player is told so it shows its button.
  bool _canFloat = false;

  @override
  void initState() {
    super.initState();

    // iOS plays video fullscreen in its own player unless told to play inline.
    final PlatformWebViewControllerCreationParams params =
        defaultTargetPlatform == TargetPlatform.iOS
        ? WebKitWebViewControllerCreationParams(allowsInlineMediaPlayback: true)
        : const PlatformWebViewControllerCreationParams();

    _controller = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            debugPrint('Player page started: $url');
            _pageReady = false;
            _sentHeight = null;
          },
          onPageFinished: (url) {
            debugPrint('Player page finished: $url');
            _pageReady = true;
            _sendRoomHeight();
          },
          onWebResourceError: (error) {
            debugPrint('Player resource error: ${error.url} ${error.description}');
            if (error.isForMainFrame ?? false) _showError(error.description);
          },
          onHttpError: (error) {
            // Only the Player itself; a missing image is not worth a banner.
            if (error.request?.uri == widget.url) {
              _showError('HTTP ${error.response?.statusCode}');
            }
          },
        ),
      );

    // Show the page's own console messages in the Flutter log.
    if (kDebugMode) {
      _controller.setOnConsoleMessage(
        (message) => debugPrint('Player console: ${message.message}'),
      );
    }

    // Android ignores the Player's fullscreen button unless the app handles it.
    final platform = _controller.platform;
    if (platform is AndroidWebViewController) {
      // Lets Chrome on this PC inspect the page (chrome://inspect).
      if (kDebugMode) AndroidWebViewController.enableDebugging(true);

      platform.setCustomWidgetCallbacks(
        onShowCustomWidget: (video, onHidden) {
          setState(() {
            _fullscreenVideo = video;
            _exitFullscreen = onHidden;
          });
          _fullscreen.show();
          SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        },
        onHideCustomWidget: _closeFullscreen,
      );
    }

    _controller.addJavaScriptChannel(
      'CadmorePlayer',
      onMessageReceived: (message) => _playerSaid(message.message),
    );

    _load();
  }

  Future<void> _load() async {
    _canFloat = await PlayerPip.isSupported();
    if (!mounted) return;
    if (_canFloat) {
      PlayerPip.onPlay = () => _tellPlayer("{method: 'play'}");
      PlayerPip.onPause = () => _tellPlayer("{method: 'pause'}");
      PlayerPip.floating.addListener(_floatingChanged);
    }
    // The Player only runs inside an iframe (opened on its own it redirects to
    // "Media Not Found"), so it is loaded the way websites embed it.
    await _controller.loadHtmlString(_embedHtml(), baseUrl: widget.url.origin);
  }

  void _playerSaid(String method) {
    debugPrint('Player said: $method');
    if (!_canFloat) return;
    switch (method) {
      case 'playStart' || 'playResumes':
        PlayerPip.setPlaying(true);
      case 'playEnd':
        PlayerPip.setPlaying(false);
      case 'pipRequested':
        PlayerPip.enter();
    }
  }

  // While floating, the Player leaves out its controls.
  void _floatingChanged() => _tellPlayer(
    "{method: 'appPipState', floating: ${PlayerPip.floating.value}}",
  );

  void _tellPlayer(String message) {
    _controller.runJavaScript(
      "document.querySelector('.cmpl_iframe').contentWindow"
      ".postMessage(JSON.stringify($message), '*');",
    );
  }

  @override
  void dispose() {
    _settle?.cancel();
    if (_canFloat) {
      PlayerPip.onPlay = null;
      PlayerPip.onPause = null;
      PlayerPip.floating.removeListener(_floatingChanged);
      PlayerPip.setPlaying(false);
    }
    if (_fullscreenVideo != null) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
  }

  void _showError(String message) {
    if (mounted) setState(() => _error = message);
  }

  void _closeFullscreen() {
    if (!mounted) return;
    _fullscreen.hide();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    setState(() {
      _fullscreenVideo = null;
      _exitFullscreen = null;
    });
  }

  /// Called on every layout with the height the app has given the web view.
  void _roomChanged(double height) {
    // The keyboard shrinks the web view for a moment. Passing that on would
    // make the Player rearrange, and could hide the box being typed in.
    if (View.of(context).viewInsets.bottom > 0) return;
    // The system bars come and go around fullscreen; the page is covered then.
    if (_fullscreenVideo != null) return;
    _roomHeight = height;
    // While something around the web view animates, this is called on every
    // frame; only the height it settles at is worth passing on.
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 150), _sendRoomHeight);
  }

  /// EMBED.js reads the window height once, when it loads. After a rotation or
  /// a resize it has to be told, with the message the Gallery host script sends.
  Future<void> _sendRoomHeight() async {
    final height = _roomHeight?.floor();
    if (!mounted || !_pageReady || height == null || height <= 0) return;
    if (height == _sentHeight) return;
    _sentHeight = height;
    debugPrint('Player room height: $height');
    await _controller.runJavaScript(
      'window.postMessage(JSON.stringify('
      "{method: 'CADMORE_VIEWPORT_HEIGHT', height: $height}), '*');",
    );
  }

  String _embedHtml() {
    const escape = HtmlEscape(HtmlEscapeMode.attribute);
    final url = _canFloat
        ? widget.url.replace(
            queryParameters: {
              ...widget.url.queryParametersAll,
              'appPip': 'true',
            },
          )
        : widget.url;
    final player = escape.convert(url.toString());
    final script = escape.convert('${widget.url.origin}/js/EMBED.js');
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <style>body { margin: 0; background: transparent; }</style>
</head>
<body>
  <script type="text/javascript" src="$script"></script>
  <div class="cmpl_iframe_div">
    <iframe src="$player" title="Cadmore Media Player" scrolling="no" frameborder="0"
      allow="encrypted-media;autoplay;fullscreen" class="cmpl_iframe" allowfullscreen
      style="overflow: hidden; border: 0; margin: 0; height: 100%; width: 100%;"></iframe>
  </div>
  <script>
    // The Player tells the page around it what it is doing; the app needs to
    // know about play, pause and its picture in picture button.
    window.addEventListener('message', function (e) {
      var frame = document.querySelector('.cmpl_iframe');
      if (!frame || e.source !== frame.contentWindow) return;
      var method;
      try { method = JSON.parse(e.data).method; } catch (x) { return; }
      if (['playStart', 'playResumes', 'playEnd', 'pipRequested'].indexOf(method) >= 0) {
        CadmorePlayer.postMessage(method);
      }
    });
  </script>
</body>
</html>
''';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // The Android back button leaves fullscreen before it leaves the screen.
      canPop: _fullscreenVideo == null,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _exitFullscreen?.call();
        _closeFullscreen();
      },
      child: OverlayPortal.overlayChildLayoutBuilder(
        controller: _fullscreen,
        overlayChildBuilder: (context, info) => Positioned.fill(
          child: ColoredBox(
            color: Colors.black,
            child: _fullscreenVideo ?? const SizedBox.shrink(),
          ),
        ),
        child: Column(
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text('Could not load: $_error'),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  _roomChanged(constraints.maxHeight);
                  return WebViewWidget(controller: _controller);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
