import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'event.dart';
import 'picture_in_picture.dart';

part 'controller.dart';

/// The Cadmore Player. It fills the space it is given.
class CadmorePlayer extends StatefulWidget {
  const CadmorePlayer({
    super.key,
    required this.url,
    this.controller,
    this.onEvent,
    this.onError,
    this.start,
    this.end,
    this.cue,
    this.pictureInPicture = true,
  });

  /// The `src` of the media's embed code.
  final Uri url;

  /// To send commands and listen to events.
  final CadmorePlayerController? controller;

  /// Every event, if you have no use for a [controller].
  final ValueChanged<CadmorePlayerEvent>? onEvent;

  /// The Player's page could not be loaded.
  final ValueChanged<String>? onError;

  /// Play only the part from [start] to [end].
  final Duration? start;
  final Duration? end;

  /// Where to begin.
  final Duration? cue;

  /// Whether it may float over other apps (Android, and only if your manifest
  /// declares it: see the README).
  final bool pictureInPicture;

  @override
  State<CadmorePlayer> createState() => _CadmorePlayerState();
}

class _CadmorePlayerState extends State<CadmorePlayer> {
  late final WebViewController _web;
  late CadmorePlayerController _controller;
  CadmorePlayerController? _own;
  final _fullscreen = OverlayPortalController();
  Widget? _fullscreenVideo;
  VoidCallback? _exitFullscreen;

  // The room the Player has (the web view's height), and what it was last told.
  double? _roomHeight;
  int? _sentHeight;
  bool _pageReady = false;
  Timer? _settle;

  // Whether the app can float, which the Player is told so it shows its button.
  bool _canFloat = false;
  late final Future<void> _checked;

  // The floating window's buttons belong to whichever player played last.
  void _pipPlay() => _controller.play();
  void _pipPause() => _controller.pause();

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? (_own = CadmorePlayerController());

    // iOS plays video fullscreen in its own player unless told to play inline,
    // and both platforms otherwise refuse play() until the viewer has tapped.
    final PlatformWebViewControllerCreationParams params =
        defaultTargetPlatform == TargetPlatform.iOS
        ? WebKitWebViewControllerCreationParams(
            allowsInlineMediaPlayback: true,
            mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
          )
        : const PlatformWebViewControllerCreationParams();

    _web = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            _pageReady = false;
            _sentHeight = null;
          },
          onPageFinished: (url) {
            _pageReady = true;
            _sendRoomHeight();
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? false) {
              widget.onError?.call(error.description);
            }
          },
          onHttpError: (error) {
            // Only the Player itself; a missing image is not worth reporting.
            if (error.request?.uri.path == widget.url.path) {
              widget.onError?.call('HTTP ${error.response?.statusCode}');
            }
          },
        ),
      );

    final platform = _web.platform;
    if (platform is AndroidWebViewController) {
      // Lets Chrome on your computer inspect the page (chrome://inspect).
      if (kDebugMode) AndroidWebViewController.enableDebugging(true);
      platform.setMediaPlaybackRequiresUserGesture(false);
      // Android ignores the fullscreen button unless the app handles it.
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

    _web.addJavaScriptChannel(
      'CadmorePlayer',
      onMessageReceived: (message) => _playerSaid(message.message),
    );

    CadmorePictureInPicture.floating.addListener(_floatingChanged);
    _checked = _checkPictureInPicture();
    _load();
  }

  @override
  void didUpdateWidget(CadmorePlayer old) {
    super.didUpdateWidget(old);
    if (widget.controller != old.controller) {
      _controller._detach();
      _own?.dispose();
      _own = null;
      _controller = widget.controller ?? (_own = CadmorePlayerController());
      _load();
    } else if (widget.url != old.url ||
        widget.start != old.start ||
        widget.end != old.end ||
        widget.cue != old.cue ||
        widget.pictureInPicture != old.pictureInPicture) {
      _load();
    }
  }

  Future<void> _checkPictureInPicture() async {
    _canFloat = await CadmorePictureInPicture.isSupported();
  }

  Future<void> _load() async {
    _controller._attach(_post);
    await _checked;
    if (!mounted) return;
    // The page takes its start, end and cue from its own address.
    final asked = {
      'start': ?widget.start,
      'end': ?widget.end,
      'cue': ?widget.cue,
    };
    final base = Uri.parse(widget.url.origin).replace(
      path: '/',
      queryParameters: asked.isEmpty
          ? null
          : asked.map((name, at) => MapEntry(name, formatTimestamp(at))),
    );
    // The Player only runs inside an iframe (opened on its own it redirects to
    // "Media Not Found"), so it is loaded the way websites embed it.
    await _web.loadHtmlString(_embedHtml(), baseUrl: '$base');
  }

  bool get _floats => _canFloat && widget.pictureInPicture;

  void _playerSaid(String message) {
    if (_floats) {
      switch (_methodOf(message)) {
        case 'playStart' || 'playResumes':
          CadmorePictureInPicture.onPlay = _pipPlay;
          CadmorePictureInPicture.onPause = _pipPause;
          CadmorePictureInPicture.setPlaying(true);
        case 'playEnd' when _ownsFloating:
          CadmorePictureInPicture.setPlaying(false);
        case 'pipRequested':
          CadmorePictureInPicture.onPlay = _pipPlay;
          CadmorePictureInPicture.onPause = _pipPause;
          CadmorePictureInPicture.enter();
      }
    }
    final event = CadmorePlayerEvent.parse(message);
    if (event == null) return;
    _controller._receive(event);
    widget.onEvent?.call(event);
  }

  String? _methodOf(String message) {
    try {
      final json = jsonDecode(message);
      return json is Map ? json['method'] as String? : null;
    } on FormatException {
      return null;
    }
  }

  bool get _ownsFloating => CadmorePictureInPicture.onPlay == _pipPlay;

  // While floating, the Player leaves out its controls.
  void _floatingChanged() => _controller.send('appPipState', {
    'floating': CadmorePictureInPicture.floating.value,
  });

  void _post(String json) {
    _web.runJavaScript(
      "document.querySelector('.cmpl_iframe')?.contentWindow"
      ".postMessage(${jsonEncode(json)}, '*');",
    );
  }

  @override
  void dispose() {
    _settle?.cancel();
    CadmorePictureInPicture.floating.removeListener(_floatingChanged);
    if (_ownsFloating) {
      CadmorePictureInPicture.onPlay = null;
      CadmorePictureInPicture.onPause = null;
      CadmorePictureInPicture.setPlaying(false);
    }
    _controller._detach();
    _own?.dispose();
    if (_fullscreenVideo != null) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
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
    await _web.runJavaScript(
      'window.postMessage(JSON.stringify('
      "{method: 'CADMORE_VIEWPORT_HEIGHT', height: $height}), '*');",
    );
  }

  String _embedHtml() {
    const escape = HtmlEscape(HtmlEscapeMode.attribute);
    final url = _floats
        ? widget.url.replace(
            queryParameters: {
              ...widget.url.queryParametersAll,
              'appPip': 'true',
            },
          )
        : widget.url;
    final player = escape.convert('$url');
    final script = escape.convert('${widget.url.origin}/js/EMBED.js');
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <style>body { margin: 0; background: transparent; }</style>
</head>
<body>
  <script>
    // Everything the Player says goes on to the app.
    window.addEventListener('message', function (e) {
      var frame = document.querySelector('.cmpl_iframe');
      if (frame && e.source === frame.contentWindow && typeof e.data === 'string') {
        CadmorePlayer.postMessage(e.data);
      }
    });
  </script>
  <script type="text/javascript" src="$script"></script>
  <div class="cmpl_iframe_div">
    <iframe src="$player" title="Cadmore Media Player" scrolling="no" frameborder="0"
      allow="encrypted-media;autoplay;fullscreen" class="cmpl_iframe" allowfullscreen
      style="overflow: hidden; border: 0; margin: 0; height: 100%; width: 100%;"></iframe>
  </div>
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
            color: const Color(0xFF000000),
            child: _fullscreenVideo ?? const SizedBox.shrink(),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            _roomChanged(constraints.maxHeight);
            return WebViewWidget(controller: _web);
          },
        ),
      ),
    );
  }
}
