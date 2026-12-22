# Examples

[Back to the overview](../README.md)

Each is a complete `lib/main.dart`. Change the address to your media's embed `src`. The first, the
simplest possible player, is in [Getting started](getting-started.md#3-show-a-player).

## Your own controls and an event log

<!-- compile: controls -->
```dart
import 'dart:async';

import 'package:cadmore_player/cadmore_player.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp(home: ControlsScreen()));

class ControlsScreen extends StatefulWidget {
  const ControlsScreen({super.key});

  @override
  State<ControlsScreen> createState() => _ControlsScreenState();
}

class _ControlsScreenState extends State<ControlsScreen> {
  final player = CadmorePlayerController();
  String status = 'Loading';

  @override
  void initState() {
    super.initState();
    player.events.listen((event) {
      if (event.method == 'playerTimeUpdate' || !mounted) return;
      setState(() => status = event.method);
    });
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  Future<void> showTime() async {
    try {
      final at = await player.currentTime();
      if (mounted) setState(() => status = 'At ${at.inSeconds} seconds');
    } on TimeoutException {
      if (mounted) setState(() => status = 'No answer');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: CadmorePlayer(
                url: Uri.parse(
                  'https://play.cadmore.media/Player/YOUR-MEDIA-ID',
                ),
                controller: player,
              ),
            ),
            Text(status),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(onPressed: player.play, child: const Text('Play')),
                TextButton(onPressed: player.pause, child: const Text('Pause')),
                TextButton(onPressed: showTime, child: const Text('Where?')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
```

## A list of videos

<!-- compile: list -->
```dart
import 'package:cadmore_player/cadmore_player.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp(home: VideoList()));

const videos = {
  'First video': 'https://play.cadmore.media/Player/FIRST-MEDIA-ID',
  'Second video': 'https://play.cadmore.media/Player/SECOND-MEDIA-ID',
};

class VideoList extends StatelessWidget {
  const VideoList({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Videos')),
      body: ListView(
        children: [
          for (final video in videos.entries)
            ListTile(
              title: Text(video.key),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: Text(video.key)),
                    body: CadmorePlayer(url: Uri.parse(video.value)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
```

Going back closes the screen and stops the video.

## Picture in picture

See [How to: picture in picture](how-to.md#picture-in-picture).
