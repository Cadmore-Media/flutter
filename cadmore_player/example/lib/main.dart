import 'dart:async';

import 'package:cadmore_player/cadmore_player.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'Cadmore Player Test', home: TestScreen());
  }
}

/// A test bench: paste a Player URL and watch it run.
class TestScreen extends StatefulWidget {
  const TestScreen({super.key});

  @override
  State<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<TestScreen> {
  // Can be preset with: flutter run --dart-define=PLAYER_URL=https://...
  final _url = TextEditingController(
    text: const String.fromEnvironment('PLAYER_URL'),
  );
  Uri? _playerUrl;
  int _loadCount = 0;
  CadmorePlayerController? _player;
  String _said = 'Events appear here.';

  // The header hides itself in landscape, where height is scarce. The handle
  // under it overrides that until the phone is next rotated.
  bool? _headerChoice;
  Orientation? _orientation;

  @override
  void initState() {
    super.initState();
    CadmorePictureInPicture.floating.addListener(_floatingChanged);
  }

  void _floatingChanged() => setState(() {});

  @override
  void dispose() {
    CadmorePictureInPicture.floating.removeListener(_floatingChanged);
    _player?.dispose();
    _url.dispose();
    super.dispose();
  }

  void _load() {
    final uri = Uri.tryParse(_url.text.trim());
    // A debug build may also load a Player on the developer's own machine.
    final local =
        kDebugMode && uri?.scheme == 'http' && uri?.host == 'localhost';
    if (uri == null || (uri.scheme != 'https' && !local) || uri.host.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a full https:// Player URL.')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final player = CadmorePlayerController();
    player.events.listen(_heard);
    final old = _player;
    setState(() {
      _player = player;
      _playerUrl = uri;
      _loadCount++;
      _said = 'Loading...';
    });
    // After the old player widget has gone.
    WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
  }

  // Where an app would pass events on to its analytics.
  void _heard(CadmorePlayerEvent event) {
    // Several a second: too many to print.
    if (event.method.endsWith('TimeUpdate')) return;
    debugPrint('Player event: ${event.method} ${event.data}');
    final detail =
        event.data['percent'] ??
        event.data['speed'] ??
        event.data['status'] ??
        event.data['time'];
    if (mounted) {
      setState(() => _said = '${event.method} ${detail ?? ''}');
    }
  }

  void _say(String text) {
    debugPrint('Player answer: $text');
    if (mounted) setState(() => _said = text);
  }

  Future<void> _askTime() async {
    try {
      _say('currentTime ${await _player?.currentTime()}');
    } on TimeoutException {
      _say('No answer');
    }
  }

  @override
  Widget build(BuildContext context) {
    final orientation = MediaQuery.orientationOf(context);
    if (orientation != _orientation) {
      _orientation = orientation;
      _headerChoice = null;
    }
    // The floating window is small: nothing but the Player goes in it.
    final floating = CadmorePictureInPicture.floating.value;
    // With nothing loaded the URL box is the whole point, so it stays.
    final showHeader =
        !floating &&
        (_playerUrl == null ||
            (_headerChoice ?? orientation == Orientation.portrait));

    return Scaffold(
      backgroundColor: floating ? Colors.black : null,
      body: SafeArea(
        child: Column(
          children: [
            // Slides up out of sight; it stays built, so the URL is kept.
            ClipRect(
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.bottomCenter,
                heightFactor: showHeader ? 1 : 0,
                child: _header(),
              ),
            ),
            _playerUrl != null && !floating
                ? _headerHandle(showHeader)
                : const SizedBox.shrink(),
            Expanded(
              // The widgets around it come and go. Without a key the player
              // would be built again when the app floats, and reload.
              key: const ValueKey('player'),
              child: _playerUrl == null
                  ? const Center(
                      child: Text('Paste a Player URL and tap Load.'),
                    )
                  : CadmorePlayer(
                      // A new key builds a fresh web view for each load.
                      key: ValueKey(_loadCount),
                      url: _playerUrl!,
                      controller: _player,
                      onError: (message) => _say('Could not load: $message'),
                    ),
            ),
            showHeader && _player != null
                ? _commands()
                : const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }

  /// A few of the commands an app can send.
  Widget _commands() {
    Widget button(String label, VoidCallback act) =>
        TextButton(onPressed: act, child: Text(label));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(_said, maxLines: 1, overflow: TextOverflow.ellipsis),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              button('Play', () => _player?.play()),
              button('Pause', () => _player?.pause()),
              button('At 60s', () => _player?.startAt(60)),
              button('Time?', _askTime),
              button('CC', () => _player?.toggleCaptions()),
              button('Mute', () => _player?.toggleMute()),
              button('1.5x', () => _player?.setSpeed(1.5)),
              button('Full', () => _player?.toggleFullScreen()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _header() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppBar(primary: false, title: const Text('Cadmore Player Test')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Player URL'),
                  onSubmitted: (_) => _load(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _load, child: const Text('Load')),
            ],
          ),
        ),
      ],
    );
  }

  /// A thin strip of its own, so it never covers the Player's controls.
  Widget _headerHandle(bool showHeader) {
    return Tooltip(
      message: showHeader ? 'Hide header' : 'Show header',
      child: InkWell(
        onTap: () {
          FocusScope.of(context).unfocus();
          setState(() => _headerChoice = !showHeader);
        },
        child: SizedBox(
          height: 24,
          width: double.infinity,
          child: Icon(showHeader ? Icons.expand_less : Icons.expand_more),
        ),
      ),
    );
  }
}
