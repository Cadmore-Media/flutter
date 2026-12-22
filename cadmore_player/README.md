# cadmore_player

The Cadmore Media Player for Flutter apps. It shows the Player in a web view, sends your app
every event the Player raises, and lets your app control it.

| | |
|---|---|
| Android | Tested on an emulator |
| iOS | Should work, **not yet tested**. No picture in picture |
| Web and desktop | Not supported |

## Install

```yaml
dependencies:
  cadmore_player:
    git:
      url: https://github.com/Cadmore-Media/flutter.git
      path: cadmore_player
```

Android needs internet access in `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

## Quick start

The `url` is the `src` of the media's embed code.

```dart
import 'package:cadmore_player/cadmore_player.dart';

final player = CadmorePlayerController();

@override
void initState() {
  super.initState();
  player.events.listen((event) {
    if (event.method == 'playStart') analytics.log('play', event.id);
  });
}

@override
Widget build(BuildContext context) => CadmorePlayer(
  url: Uri.parse('https://play.cadmore.media/Player/<media id>'),
  controller: player,
);

@override
void dispose() {
  player.dispose();
  super.dispose();
}
```

The player fills the space you give it, so put it in an `Expanded`, a `SizedBox` or similar.

### Options

| `CadmorePlayer` | |
|---|---|
| `url` | The media's player address |
| `controller` | Sends commands, carries events |
| `onEvent` | Every event, if you do not need a controller |
| `onError` | The page could not be loaded |
| `start`, `end` | Play only this part (`Duration`) |
| `cue` | Where to begin (`Duration`) |
| `pictureInPicture` | `true` unless you turn it off |

## Events

`player.events` is a stream of `CadmorePlayerEvent`. The names are those of the Player's
JavaScript events, so analytics written for a website carry over.

Every event has `method` (its name), `id` (Cadmore media id), `altId` (your own id), `title`,
`key` (the frame's id) and `data` (all of the message's properties). The first events have an
empty `key`.

| `method` | `data` | When |
|---|---|---|
| `playerStarted` | | The page has started loading |
| `playerLoading` | | The Player is being built |
| `player_keyed` | | The frame has its id |
| `loaded` | | The media's data has loaded |
| `playerLoaded` | | **Ready.** Sent once |
| `playStart` | | First play |
| `playResumes` | | Play after a pause |
| `playing` | | The video element is playing; may repeat |
| `playEnd` | | Stopped, including every pause |
| `playerEnded` | | Played to the end |
| `playerTimeUpdate` | `time` (seconds) | About every 200 ms of play |
| `percent_watched` | `percent` | At intervals; counts what was watched, not the position |
| `playUntilTimeUpdate` | `time` | During `playUntil` |
| `playedUntil` | | `playUntil` reached its end |
| `speedChange` | `speed` | Speed changed |
| `hotspot` | `hotspotkey`, `top`, `left`, `right`, `bottom` | The viewer drew a box |
| `clickButton` | | The viewer pressed the on-video button |

Replies to questions (`currentTime`, `playState` and so on) are events too. An event added to the
Player later reaches your app without a new version of this package.

## Commands

| Controller | Player message | |
|---|---|---|
| `play()`, `pause()`, `stop()` | `play`, `pause`, `stop` | `play` is ignored during an ad |
| `startAt(seconds)` | `startAt` | Play from this time |
| `playSegment(start, end)` | `playSegment` | Play a part, then stop |
| `playUntil(start, end)` | `playuntil` | The same, with progress events |
| `mute()`, `unmute()`, `toggleMute()` | `mute`, `toggleMute` | `mute` shows the viewer a message |
| `setVolume(0.0 to 1.0)` | `setVolume` | Phones may ignore it |
| `setSpeed(1.5)` | `setPlayspeed` | |
| `toggleCaptions()` | `toggleCC` | |
| `toggleFullScreen()` | `fullScreen` | With the transcript. **Needs a tap: see limits** |
| `toggleFullScreenVideoOnly()` | `fullScreenVideoOnly` | Video only. **See limits** |
| `collapseTranscript()` | `collapseTranscript` | |
| `changeLanguage('es', 'Spanish')` | `changeLanguage` | |
| `hotspot(key)` | `hotspot` | |
| `focus()` | `focus` | |
| `send(method, parameters)` | any | For messages not listed |

Questions return a `Future`, and throw `TimeoutException` if there is no answer in five seconds:

| Controller | Returns |
|---|---|
| `currentTime()` | `Duration`, as the viewer sees it |
| `currentRealTime()` | `Duration` in the video file, including trimmed parts |
| `isPlaying()`, `isMuted()`, `areCaptionsOn()`, `isFullScreen()` | `bool` |

Commands given before the Player is ready are held and sent when it is. `await player.ready` if
you need to know.

## Picture in picture (Android)

Android's web view has no picture in picture, so **the whole app** floats in a small window. It
floats when the viewer leaves the app while media is playing, or presses **Picture in picture** in
the Player (in its ⋮ menu on a narrow screen).

1. In `AndroidManifest.xml`, add to your activity:

   ```xml
   android:supportsPictureInPicture="true"
   ```

2. Hide everything except the player while floating:

   ```dart
   ValueListenableBuilder(
     valueListenable: CadmorePictureInPicture.floating,
     builder: (context, floating, _) => Column(children: [
       if (!floating) yourHeader,
       Expanded(
         key: const ValueKey('player'),
         child: CadmorePlayer(url: url),
       ),
     ]),
   )
   ```

   **Keep that key.** Without it Flutter builds the player again when the widgets around it
   change, and the media starts over. If the two layouts are more different than this, give the
   `CadmorePlayer` a `GlobalKey`.

Without step 1 everything else works and the app simply never floats. The floating window has
play/pause, and closing it pauses. The app does not float during an ad.

## Limits

- Tested on Android only.
- `toggleFullScreen()` and `toggleFullScreenVideoOnly()` did nothing in testing: the web view
  wants a tap for full screen. The
  Player's own button works.
- Links that open a new window (ad click-throughs, sharing, downloads) have not been tested.
- Cadmore Galleries are not covered; this shows one player.
- Audio items have not been tried in picture in picture.

## The example

`example/` is a test app: paste a player address, watch the events and try the commands.

```
cd example
flutter run
```

## Terms

No license has been chosen yet. All rights reserved by Cadmore Media.
