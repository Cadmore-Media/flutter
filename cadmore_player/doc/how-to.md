# How to

[Back to the overview](../README.md)

The snippets assume a `player` field on your `State`:

```dart
final player = CadmorePlayerController();

@override
void dispose() {
  player.dispose();
  super.dispose();
}
```

and `CadmorePlayer(url: url, controller: player)` in `build`. See [Examples](examples.md) for whole
files.

## Send events to your analytics

```dart
@override
void initState() {
  super.initState();
  player.events.listen((event) {
    switch (event.method) {
      case 'playStart':
        track('video_start', event.id);
      case 'playerEnded':
        track('video_complete', event.id);
      case 'percent_watched':
        track('video_progress', event.id, '${event.data['percent']}');
    }
  });
}
```

`track` stands for your analytics call. `event.altId` is your own id for the media, if it has one.

Before you count:

- `playStart` is sent once per load. Count plays with it.
- `playEnd` means "stopped", not "finished". It comes with every pause, seek and ad start. Use
  `playerEnded` for completion.
- `speedChange` also arrives, with speed 1, whenever playback resumes.
- `playerTimeUpdate` comes several times a second. Do not send each one to a server.

## Build your own controls

```dart
TextButton(onPressed: player.play, child: const Text('Play')),
TextButton(onPressed: player.pause, child: const Text('Pause')),
TextButton(onPressed: () => player.startAt(90), child: const Text('Jump to 1:30')),
TextButton(onPressed: () => player.setSpeed(1.5), child: const Text('1.5x')),
```

The Player keeps its own controls too.

## Ask where playback is

```dart
final at = await player.currentTime(); // Duration
final playing = await player.isPlaying(); // bool
```

Both can throw `TimeoutException` if there is no answer in five seconds.

## Start at a given point, or play one part

```dart
CadmorePlayer(url: url, cue: const Duration(minutes: 1))

CadmorePlayer(
  url: url,
  start: const Duration(seconds: 30),
  end: const Duration(seconds: 45),
)
```

To play a part after loading: `player.playSegment(from, to)`. To be told when it gets there, use
`player.playUntil(from, to)` and listen for `playedUntil`.

## Resume where the viewer stopped

Remember the position as it plays:

```dart
double seconds = 0;

player.events.listen((event) {
  if (event.method == 'playerTimeUpdate') {
    seconds = double.tryParse('${event.data['time']}') ?? seconds;
  }
});
```

Save `seconds` when the viewer leaves (in your database or preferences). Next time:

```dart
CadmorePlayer(url: url, cue: Duration(milliseconds: (saved * 1000).round()))
```

Changing `cue` on a player that is already showing reloads it, so pass the saved value once.

## Put it in a scrolling page

The player needs a height. Inside a `ListView` or `SingleChildScrollView`, give it one:

```dart
SizedBox(height: 400, child: CadmorePlayer(url: url))
```

With more height than the video needs, the Player shows its transcript below.

## Full screen

The Player's own full screen button works, and the Android back button leaves full screen. The
command `toggleFullScreen()` worked on an iPhone simulator but does nothing on Android, where the
web view wants a tap.

## Picture in picture

Android only.

**1.** In `android/app/src/main/AndroidManifest.xml`, add to your `<activity>`:

```xml
android:supportsPictureInPicture="true"
```

**2.** While the app floats, show only the player:

<!-- compile: floating -->
```dart
import 'package:cadmore_player/cadmore_player.dart';
import 'package:material_ui/material_ui.dart';

class FloatingScreen extends StatelessWidget {
  const FloatingScreen({super.key, required this.url});

  final Uri url;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: CadmorePictureInPicture.floating,
      builder: (context, floating, _) => Scaffold(
        appBar: floating ? null : AppBar(title: const Text('My video')),
        body: SafeArea(
          child: Column(
            children: [
              if (!floating) const Text('About this video'),
              Expanded(
                key: const ValueKey('player'),
                child: CadmorePlayer(url: url),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

**Keep the key.** Without it Flutter builds the player again when the widgets around it change, and
the video starts over.

That is all. It floats when the viewer leaves the app while playing, or presses
**Picture in picture** in the Player (under ⋮ on a phone). Android 8 or later.

To turn it off for one player: `CadmorePlayer(url: url, pictureInPicture: false)`.

## Move to another screen

The player carries on when you open another screen over it. Pause it first:

```dart
player.pause();
Navigator.push(context, MaterialPageRoute(builder: (_) => const NextScreen()));
```

## Show a different video

Give the widget a new key, and it starts fresh:

```dart
CadmorePlayer(key: ValueKey(mediaUrl), url: mediaUrl)
```

## Show a message when it cannot load

```dart
CadmorePlayer(url: url, onError: (message) => setState(() => error = message))
```

This covers no network and server errors. A wrong media id shows the Player's own "not found" page
and may not call `onError`.
