import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'player_pip.dart';
import 'player_view.dart';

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

  // The header hides itself in landscape, where height is scarce. The handle
  // under it overrides that until the phone is next rotated.
  bool? _headerChoice;
  Orientation? _orientation;

  @override
  void initState() {
    super.initState();
    PlayerPip.floating.addListener(_floatingChanged);
  }

  void _floatingChanged() => setState(() {});

  @override
  void dispose() {
    PlayerPip.floating.removeListener(_floatingChanged);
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
    setState(() {
      _playerUrl = uri;
      _loadCount++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final orientation = MediaQuery.orientationOf(context);
    if (orientation != _orientation) {
      _orientation = orientation;
      _headerChoice = null;
    }
    // The floating window is small: nothing but the Player goes in it.
    final floating = PlayerPip.floating.value;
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
            if (_playerUrl != null && !floating) _headerHandle(showHeader),
            Expanded(
              child: _playerUrl == null
                  ? const Center(
                      child: Text('Paste a Player URL and tap Load.'),
                    )
                  : PlayerView(
                      // A new key builds a fresh web view for each load.
                      key: ValueKey(_loadCount),
                      url: _playerUrl!,
                    ),
            ),
          ],
        ),
      ),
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
